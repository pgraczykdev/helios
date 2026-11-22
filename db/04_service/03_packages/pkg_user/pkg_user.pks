CREATE OR REPLACE PACKAGE helios_service.pkg_user AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user (Specification)
    -- Description: User registration, PBKDF2-HMAC-SHA512 password hashing via
    --              DBMS_CRYPTO, Oracle APEX custom authentication, account
    --              lifecycle management, and user activity auditing.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, Enterprise Logger instrumentation.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_user_id       IS helios_service.user_tbl.user_id%TYPE;
    SUBTYPE t_username      IS helios_service.user_tbl.username%TYPE;
    SUBTYPE t_email         IS helios_service.user_tbl.email%TYPE;
    SUBTYPE t_password_hash IS helios_service.user_tbl.password_hash%TYPE;
    SUBTYPE t_is_active     IS helios_service.user_tbl.is_active%TYPE;

    /**
     * Validates an email address syntax against the platform regex policy.
     *
     * @param  pi_email Email address candidate to validate.
     * @return TRUE if the email is non-null and syntactically valid, FALSE otherwise.
     */
    FUNCTION f_is_valid_email(
        pi_email IN VARCHAR2
    ) RETURN BOOLEAN;

    /**
     * Checks whether a user account with the given username already exists.
     *
     * @param  pi_username Username to check (matched case-insensitively).
     * @return TRUE if the username exists in USER_TBL, FALSE otherwise.
     */
    FUNCTION f_user_exists(
        pi_username IN t_username
    ) RETURN BOOLEAN;

    /**
     * Checks whether an email address is already registered to a user account.
     *
     * @param  pi_email Email address to check (matched case-insensitively).
     * @return TRUE if the email exists in USER_TBL, FALSE otherwise.
     */
    FUNCTION f_email_exists(
        pi_email IN t_email
    ) RETURN BOOLEAN;

    /**
     * Generates a salted PBKDF2-HMAC-SHA512 password hash using DBMS_CRYPTO.
     * Output format: pbkdf2_hmac_sha512$<iterations>$<salt_hex>$<hash_hex>.
     *
     * @param  pi_password Plain-text password to hash.
     * @return Self-contained salted hash string suitable for USER_TBL.PASSWORD_HASH.
     * @throws -20101 If password is NULL or shorter than the minimum length.
     */
    FUNCTION f_hash_password(
        pi_password IN VARCHAR2
    ) RETURN t_password_hash;

    /**
     * Verifies a plain-text password against a stored PBKDF2 hash string using
     * constant-time comparison to mitigate timing side-channel attacks.
     *
     * @param  pi_password    Plain-text password candidate to verify.
     * @param  pi_stored_hash Stored hash string from USER_TBL.PASSWORD_HASH.
     * @return TRUE if the password matches the stored hash, FALSE otherwise.
     */
    FUNCTION f_verify_password(
        pi_password    IN VARCHAR2,
        pi_stored_hash IN t_password_hash
    ) RETURN BOOLEAN;

    /**
     * Registers a new user account with a salted PBKDF2 password hash,
     * optionally assigns an initial RBAC role via pkg_role, and logs a REGISTER audit event.
     *
     * @param  pi_username  Unique login name (normalized to lowercase).
     * @param  pi_email     Unique email address (normalized to lowercase).
     * @param  pi_password  Plain-text password (validated and hashed via DBMS_CRYPTO).
     * @param  pi_role_name Optional initial role name (defaults to pkg_role_const.gc_role_viewer).
     * @param  pi_is_active Initial account active status (defaults to FALSE, matching table default).
     * @param  pi_commit    Controls transaction autonomy: TRUE issues COMMIT on success.
     * @return Surrogate primary key (USER_ID) of the newly created user.
     * @throws -20100 If username or email is missing or malformed.
     * @throws -20101 If password does not meet the minimum length policy.
     * @throws -20102 If username already exists.
     * @throws -20103 If email already exists.
     * @throws -20121 If pi_role_name is specified and does not exist in ROLE_TBL.
     */
    FUNCTION f_register_user(
        pi_username  IN t_username,
        pi_email     IN t_email,
        pi_password  IN VARCHAR2,
        pi_role_name IN pkg_role.t_role_name DEFAULT pkg_role_const.gc_role_viewer,
        pi_is_active IN t_is_active DEFAULT FALSE,
        pi_commit    IN BOOLEAN DEFAULT TRUE
    ) RETURN t_user_id;

    /**
     * Verifies credentials for an active user and records LOGIN_SUCCESS or
     * LOGIN_FAILED in USER_ACTIVITY_TBL via an autonomous transaction.
     *
     * @param  pi_username Username or login identifier (matched case-insensitively).
     * @param  pi_password Plain-text password to verify.
     * @return TRUE if the user exists, is active, and the password matches; FALSE otherwise.
     */
    FUNCTION f_verify_credentials(
        pi_username IN t_username,
        pi_password IN VARCHAR2
    ) RETURN BOOLEAN;

    /**
     * Oracle APEX Custom Authentication Scheme entrypoint.
     * Uses APEX-mandated parameter names (p_username, p_password) and delegates
     * to f_verify_credentials. Never raises unhandled exceptions to the login UI.
     *
     * @param  p_username Username supplied by Oracle APEX login flow.
     * @param  p_password Password supplied by Oracle APEX login flow.
     * @return TRUE if authentication succeeds, FALSE otherwise.
     */
    FUNCTION f_authenticate(
        p_username IN VARCHAR2,
        p_password IN VARCHAR2
    ) RETURN BOOLEAN;

    /**
     * Changes the password of an existing active user after verifying the
     * current password and records a PASSWORD_CHANGED audit event.
     *
     * @param  pi_username     Username of the target account.
     * @param  pi_old_password Current plain-text password for verification.
     * @param  pi_new_password New plain-text password to hash and store.
     * @param  pi_commit       Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20101 If new password does not meet the minimum length policy.
     * @throws -20105 If user does not exist, is inactive, or current password is invalid.
     */
    PROCEDURE p_change_password(
        pi_username     IN t_username,
        pi_old_password IN VARCHAR2,
        pi_new_password IN VARCHAR2,
        pi_commit       IN BOOLEAN DEFAULT TRUE
    );

    /**
     * Activates (TRUE) or deactivates (FALSE) a user account and logs the event.
     *
     * @param  pi_username  Username of the target account.
     * @param  pi_is_active Target active status (TRUE or FALSE).
     * @param  pi_commit    Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20100 If pi_is_active is NULL.
     * @throws -20104 If user does not exist.
     */
    PROCEDURE p_set_user_active(
        pi_username  IN t_username,
        pi_is_active IN t_is_active,
        pi_commit    IN BOOLEAN DEFAULT TRUE
    );

END pkg_user;
/
