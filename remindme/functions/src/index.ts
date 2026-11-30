import { getAuth, type UserRecord } from "firebase-admin/auth";
import { initializeApp } from "firebase-admin/app";
import {
  getFirestore,
  type DocumentData,
  type DocumentReference,
} from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();

const auth = getAuth();
const db = getFirestore();
const childEmailDomain = "children.remindme.invalid";

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function errorCode(error: unknown): string | undefined {
  if (isRecord(error) && typeof error.code === "string") {
    return error.code;
  }
  return undefined;
}

function verifyChildProfile(
  profile: DocumentData | undefined,
  parentUid: string,
  childUid: string,
): string {
  if (
    profile === undefined ||
    profile.parentUid !== parentUid ||
    profile.authUid !== childUid ||
    profile.role !== "child"
  ) {
    throw new HttpsError(
      "permission-denied",
      "This child account does not belong to your account.",
    );
  }

  if (
    typeof profile.username !== "string" ||
    profile.username.trim() !== profile.username ||
    profile.username.includes("/")
  ) {
    throw new HttpsError(
      "failed-precondition",
      "The child account has an invalid username.",
    );
  }

  return profile.username.toLowerCase();
}

function verifyUsernameRecord(
  data: DocumentData | undefined,
  parentUid: string,
  childUid: string,
): void {
  if (
    data === undefined ||
    data.parentUid !== parentUid ||
    data.uid !== childUid ||
    data.role !== "child"
  ) {
    throw new HttpsError(
      "permission-denied",
      "The child account ownership record is invalid.",
    );
  }
}

async function getChildAccount(
  parentUid: string,
  childUid: string,
): Promise<{
  profileRef: DocumentReference;
  usernameRef: DocumentReference;
  username: string;
  authUser?: UserRecord;
}> {
  const profileRef = db.doc(`users/${parentUid}/children/${childUid}`);
  const profileSnapshot = await profileRef.get();
  if (!profileSnapshot.exists) {
    throw new HttpsError("not-found", "Child account not found.");
  }

  const username = verifyChildProfile(
    profileSnapshot.data(),
    parentUid,
    childUid,
  );
  const usernameRef = db.doc(`usernames/${username}`);
  const usernameSnapshot = await usernameRef.get();
  verifyUsernameRecord(usernameSnapshot.data(), parentUid, childUid);

  let authUser: UserRecord;
  try {
    authUser = await auth.getUser(childUid);
  } catch (error) {
    if (errorCode(error) === "auth/user-not-found") {
      return { profileRef, usernameRef, username };
    }
    logger.error("Could not look up child authentication account.", error);
    throw new HttpsError(
      "internal",
      "Could not verify the child's sign-in account.",
    );
  }

  if (authUser.email !== `${username}@${childEmailDomain}`) {
    throw new HttpsError(
      "permission-denied",
      "The child sign-in account does not match its username.",
    );
  }

  return { profileRef, usernameRef, username, authUser };
}

export const manageChildAccount = onCall(async (request) => {
  const parentUid = request.auth?.uid;
  if (parentUid === undefined) {
    throw new HttpsError(
      "unauthenticated",
      "Sign in before managing child accounts.",
    );
  }

  const data = request.data;
  if (!isRecord(data)) {
    throw new HttpsError("invalid-argument", "Invalid request.");
  }

  const { action, childUid } = data;
  if (action !== "rename" && action !== "delete") {
    throw new HttpsError("invalid-argument", "Unsupported account action.");
  }

  if (
    typeof childUid !== "string" ||
    childUid.length === 0 ||
    childUid.includes("/")
  ) {
    throw new HttpsError("invalid-argument", "Invalid child account ID.");
  }

  const child = await getChildAccount(parentUid, childUid);

  if (action === "rename") {
    const name =
      typeof data.name === "string" ? data.name.trim() : "";
    if (name.length === 0 || name.length > 100) {
      throw new HttpsError(
        "invalid-argument",
        "Enter a name between 1 and 100 characters.",
      );
    }
    if (child.authUser === undefined) {
      throw new HttpsError(
        "not-found",
        "The child's sign-in account no longer exists.",
      );
    }

    const previousDisplayName = child.authUser.displayName;
    try {
      await auth.updateUser(childUid, { displayName: name });
    } catch (error) {
      logger.error("Could not update child authentication name.", error);
      throw new HttpsError("internal", "Could not update the child name.");
    }

    try {
      await db.runTransaction(async (transaction) => {
        const [profileSnapshot, usernameSnapshot] = await Promise.all([
          transaction.get(child.profileRef),
          transaction.get(child.usernameRef),
        ]);
        const currentUsername = verifyChildProfile(
          profileSnapshot.data(),
          parentUid,
          childUid,
        );
        if (currentUsername !== child.username) {
          throw new HttpsError(
            "failed-precondition",
            "The child's username changed. Reload and try again.",
          );
        }
        verifyUsernameRecord(usernameSnapshot.data(), parentUid, childUid);
        transaction.update(child.profileRef, { name });
      });
    } catch (error) {
      try {
        await auth.updateUser(childUid, {
          displayName: previousDisplayName,
        });
      } catch (rollbackError) {
        logger.error(
          "Could not restore child authentication name after profile update failed.",
          { error, rollbackError },
        );
        throw new HttpsError(
          "internal",
          "The name update failed and could not be rolled back.",
        );
      }
      if (error instanceof HttpsError) {
        throw error;
      }
      logger.error("Could not update child profile name.", error);
      throw new HttpsError("internal", "Could not update the child name.");
    }

    return { success: true };
  }

  if (child.authUser !== undefined) {
    try {
      await auth.deleteUser(childUid);
    } catch (error) {
      if (errorCode(error) !== "auth/user-not-found") {
        logger.error("Could not delete child authentication account.", error);
        throw new HttpsError(
          "internal",
          "Could not delete the child's sign-in account.",
        );
      }
    }
  }

  await db.runTransaction(async (transaction) => {
    const [profileSnapshot, usernameSnapshot] = await Promise.all([
      transaction.get(child.profileRef),
      transaction.get(child.usernameRef),
    ]);

    if (profileSnapshot.exists) {
      const currentUsername = verifyChildProfile(
        profileSnapshot.data(),
        parentUid,
        childUid,
      );
      if (currentUsername !== child.username) {
        throw new HttpsError(
          "failed-precondition",
          "The child's username changed. Reload and try again.",
        );
      }
      verifyUsernameRecord(usernameSnapshot.data(), parentUid, childUid);
      transaction.delete(child.profileRef);
      transaction.delete(child.usernameRef);
    }
  });

  return { success: true };
});
