CREATE OR REPLACE PACKAGE BODY helios_service.pkg_user AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_user
    -- Description: Implementation of PBKDF2-HMAC-SHA512 password hashing via
    --              Oracle DBMS_CRYPTO, user registration, APEX authentication,
    --              account lifecycle management, and activity auditing.
    -- Security: Plain-text passwords and hashes are NEVER written to Logger.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, native Oracle 23ai/26ai SQL BOOLEAN,
    --            Enterprise Logger instrumentation.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Constant-time RAW equality check
    -- ------------------------------------------------------------------------
    /**
     * Compares two RAW buffers in constant time using XOR across all bytes
     * without early exit to mitigate timing side-channel attacks.
     *
     * @param  pi_raw_a First RAW byte buffer.
     * @param  pi_raw_b Second RAW byte buffer.
     * @return TRUE if both buffers are non-null, equal in length, and identical.
     */
    FUNCTION f_constant_time_equals(
        pi_raw_a IN RAW,
        pi_raw_b IN RAW
    ) RETURN BOOLEAN IS
        l_len_a PLS_INTEGER;
        l_len_b PLS_INTEGER;
        l_xor   RAW(2000);
        l_diff  PLS_INTEGER := 0;
    BEGIN
        IF pi_raw_a IS NULL OR pi_raw_b IS NULL THEN
            RETURN FALSE;
        END IF;

        l_len_a := UTL_RAW.LENGTH(pi_raw_a);
        l_len_b := UTL_RAW.LENGTH(pi_raw_b);

        IF l_len_a <> l_len_b THEN
            RETURN FALSE;
        END IF;

        l_xor := UTL_RAW.BIT_XOR(pi_raw_a, pi_raw_b);

        FOR l_idx IN 1 .. l_len_a LOOP
            IF UTL_RAW.SUBSTR(l_xor, l_idx, 1) <> HEXTORAW('00') THEN
                l_diff := 1;
            END IF;
        END LOOP;

        RETURN l_diff = 0;
    END f_constant_time_equals;

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Resolve DBMS_CRYPTO PBKDF2 algorithm constant
    -- ------------------------------------------------------------------------
    /**
     * Maps a stored algorithm identifier to its DBMS_CRYPTO constant.
     *
     * @param  pi_algo_name Stored algorithm descriptor (e.g. pbkdf2_hmac_sha512).
     * @return Corresponding DBMS_CRYPTO KDF2 constant, or NULL if unsupported.
     */
    FUNCTION f_resolve_kdf_type(
        pi_algo_name IN VARCHAR2
    ) RETURN PLS_INTEGER IS
    BEGIN
        RETURN CASE LOWER(pi_algo_name)
            WHEN pkg_user_const.gc_hash_algo_pbkdf2_sha512 THEN DBMS_CRYPTO.KDF2_HMAC_SHA2_512
            WHEN pkg_user_const.gc_hash_algo_pbkdf2_sha256 THEN DBMS_CRYPTO.KDF2_HMAC_SHA2_256
            ELSE NULL
        END;
    END f_resolve_kdf_type;

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Lookup user_id by username
    -- ------------------------------------------------------------------------
    /**
     * Resolves USER_ID for a normalized username or raises e_user_not_found.
     *
     * @param  pi_username Username (normalized case-insensitively).
     * @return Matching USER_ID from USER_TBL.
     * @throws -20104 If no matching user exists.
     */
    FUNCTION f_get_user_id(
        pi_username IN t_username
    ) RETURN t_user_id IS
        l_user_id  t_user_id;
        l_username t_username := LOWER(TRIM(pi_username));
    BEGIN
        SELECT user_id
          INTO l_user_id
          FROM helios_service.user_tbl
         WHERE username = l_username;

        RETURN l_user_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_user_not_found,
                pkg_user_err.gc_err_msg_user_not_found || l_username
            );
    END f_get_user_id;

    -- ------------------------------------------------------------------------
    -- 0.1 FUNCTION f_is_valid_email
    -- ------------------------------------------------------------------------
    /**
     * Validates an email address syntax against the platform regex policy.
     *
     * @param  pi_email Email address candidate to validate.
     * @return TRUE if the email is non-null and syntactically valid, FALSE otherwise.
     */
    FUNCTION f_is_valid_email(
        pi_email IN VARCHAR2
    ) RETURN BOOLEAN IS
        l_email VARCHAR2(320 CHAR) := LOWER(TRIM(pi_email));
    BEGIN
        IF l_email IS NULL OR INSTR(l_email, '..') > 0 THEN
            RETURN FALSE;
        END IF;

        RETURN REGEXP_LIKE(l_email, pkg_user_const.gc_email_regex);
    END f_is_valid_email;

    -- ------------------------------------------------------------------------
    -- 0.2 FUNCTION f_user_exists
    -- ------------------------------------------------------------------------
    /**
     * Checks whether a user account with the given username already exists.
     *
     * @param  pi_username Username to check (matched case-insensitively).
     * @return TRUE if the username exists in USER_TBL, FALSE otherwise.
     */
    FUNCTION f_user_exists(
        pi_username IN t_username
    ) RETURN BOOLEAN IS
        l_username t_username := LOWER(TRIM(pi_username));
        l_exists   BOOLEAN    := FALSE;
    BEGIN
        IF l_username IS NULL THEN
            RETURN FALSE;
        END IF;

        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_tbl
             WHERE username = l_username
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    END f_user_exists;

    -- ------------------------------------------------------------------------
    -- 0.3 FUNCTION f_email_exists
    -- ------------------------------------------------------------------------
    /**
     * Checks whether an email address is already registered to a user account.
     *
     * @param  pi_email Email address to check (matched case-insensitively).
     * @return TRUE if the email exists in USER_TBL, FALSE otherwise.
     */
    FUNCTION f_email_exists(
        pi_email IN t_email
    ) RETURN BOOLEAN IS
        l_email  t_email := LOWER(TRIM(pi_email));
        l_exists BOOLEAN := FALSE;
    BEGIN
        IF l_email IS NULL THEN
            RETURN FALSE;
        END IF;

        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_tbl
             WHERE email = l_email
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    END f_email_exists;

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_hash_password
    -- ------------------------------------------------------------------------
    /**
     * Generates a salted PBKDF2-HMAC-SHA512 password hash using DBMS_CRYPTO.
     *
     * @param  pi_password Plain-text password to hash.
     * @return Self-contained salted hash string (algorithm$iterations$salt_hex$hash_hex).
     * @throws -20101 If password is NULL or shorter than the minimum length.
     */
    FUNCTION f_hash_password(
        pi_password IN VARCHAR2
    ) RETURN t_password_hash IS
        lc_scope      CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_hash_password';
        l_salt_raw    RAW(64);
        l_derived_raw RAW(64);
        l_hash_str    t_password_hash;
    BEGIN
        logger.log(p_text => 'START', p_scope => lc_scope);

        IF pi_password IS NULL OR LENGTH(pi_password) < pkg_user_const.gc_min_password_length THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_weak_password,
                pkg_user_err.gc_err_msg_weak_password
            );
        END IF;

        l_salt_raw := DBMS_CRYPTO.RANDOMBYTES(pkg_user_const.gc_pbkdf2_salt_bytes);

        l_derived_raw := DBMS_CRYPTO.PBKDF2(
            typ    => DBMS_CRYPTO.KDF2_HMAC_SHA2_512,
            pass   => UTL_I18N.STRING_TO_RAW(pi_password, pkg_user_const.gc_password_charset),
            salt   => l_salt_raw,
            iter   => pkg_user_const.gc_pbkdf2_iterations,
            keylen => pkg_user_const.gc_pbkdf2_keylen_bytes
        );

        l_hash_str := pkg_user_const.gc_hash_algo_pbkdf2_sha512
                      || pkg_user_const.gc_hash_delimiter || TO_CHAR(pkg_user_const.gc_pbkdf2_iterations)
                      || pkg_user_const.gc_hash_delimiter || RAWTOHEX(l_salt_raw)
                      || pkg_user_const.gc_hash_delimiter || RAWTOHEX(l_derived_raw);

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_hash_str;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to generate password hash', p_scope => lc_scope);
            RAISE;
    END f_hash_password;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_verify_password
    -- ------------------------------------------------------------------------
    /**
     * Verifies a plain-text password against a stored PBKDF2 hash string using
     * constant-time comparison.
     *
     * @param  pi_password    Plain-text password candidate to verify.
     * @param  pi_stored_hash Stored hash string from USER_TBL.PASSWORD_HASH.
     * @return TRUE if the password matches the stored hash, FALSE otherwise.
     */
    FUNCTION f_verify_password(
        pi_password    IN VARCHAR2,
        pi_stored_hash IN t_password_hash
    ) RETURN BOOLEAN IS
        lc_scope       CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_verify_password';
        l_pos1         PLS_INTEGER;
        l_pos2         PLS_INTEGER;
        l_pos3         PLS_INTEGER;
        l_pos4         PLS_INTEGER;
        l_algo_name    VARCHAR2(50 CHAR);
        l_kdf_type     PLS_INTEGER;
        l_iterations   PLS_INTEGER;
        l_salt_raw     RAW(64);
        l_expected_raw RAW(128);
        l_computed_raw RAW(128);
        l_is_match     BOOLEAN := FALSE;
    BEGIN
        logger.log(p_text => 'START', p_scope => lc_scope);

        IF pi_password IS NULL OR pi_stored_hash IS NULL THEN
            logger.log(p_text => 'END', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        l_pos1 := INSTR(pi_stored_hash, pkg_user_const.gc_hash_delimiter, 1, 1);
        l_pos2 := INSTR(pi_stored_hash, pkg_user_const.gc_hash_delimiter, 1, 2);
        l_pos3 := INSTR(pi_stored_hash, pkg_user_const.gc_hash_delimiter, 1, 3);
        l_pos4 := INSTR(pi_stored_hash, pkg_user_const.gc_hash_delimiter, 1, 4);

        IF l_pos1 <= 1
           OR l_pos2 <= l_pos1 + 1
           OR l_pos3 <= l_pos2 + 1
           OR l_pos4 <> 0
           OR l_pos3 >= LENGTH(pi_stored_hash)
        THEN
            logger.log_warn(p_text => 'Malformed stored password hash format encountered', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        l_algo_name  := SUBSTR(pi_stored_hash, 1, l_pos1 - 1);
        l_kdf_type   := f_resolve_kdf_type(pi_algo_name => l_algo_name);
        l_iterations := TO_NUMBER(SUBSTR(pi_stored_hash, l_pos1 + 1, l_pos2 - l_pos1 - 1));

        IF l_kdf_type IS NULL OR l_iterations <= 0 THEN
            logger.log_warn(p_text => 'Unsupported hash algorithm or invalid iteration count', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        l_salt_raw     := HEXTORAW(SUBSTR(pi_stored_hash, l_pos2 + 1, l_pos3 - l_pos2 - 1));
        l_expected_raw := HEXTORAW(SUBSTR(pi_stored_hash, l_pos3 + 1));

        l_computed_raw := DBMS_CRYPTO.PBKDF2(
            typ    => l_kdf_type,
            pass   => UTL_I18N.STRING_TO_RAW(pi_password, pkg_user_const.gc_password_charset),
            salt   => l_salt_raw,
            iter   => l_iterations,
            keylen => UTL_RAW.LENGTH(l_expected_raw)
        );

        l_is_match := f_constant_time_equals(
            pi_raw_a => l_computed_raw,
            pi_raw_b => l_expected_raw
        );

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_is_match;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Password verification failed unexpectedly', p_scope => lc_scope);
            RETURN FALSE;
    END f_verify_password;

    -- ------------------------------------------------------------------------
    -- 3. FUNCTION f_register_user
    -- ------------------------------------------------------------------------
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
    ) RETURN t_user_id IS
        lc_scope        CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_register_user';
        l_params        logger.tab_param;
        l_username      t_username := LOWER(TRIM(pi_username));
        l_email         t_email    := LOWER(TRIM(pi_email));
        l_password_hash t_password_hash;
        l_user_id       t_user_id;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_email', p_val => l_email);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
        logger.append_param(p_params => l_params, p_name => 'pi_is_active', p_val => pi_is_active);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_username IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_invalid_input,
                pkg_user_err.gc_err_msg_invalid_input || 'pi_username'
            );
        END IF;

        IF NOT f_is_valid_email(pi_email => l_email) THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_invalid_input,
                pkg_user_err.gc_err_msg_invalid_input || 'pi_email'
            );
        END IF;

        IF f_user_exists(pi_username => l_username) THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_user_exists,
                pkg_user_err.gc_err_msg_user_exists || l_username
            );
        END IF;

        IF f_email_exists(pi_email => l_email) THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_email_exists,
                pkg_user_err.gc_err_msg_email_exists || l_email
            );
        END IF;

        l_password_hash := f_hash_password(pi_password => pi_password);

        INSERT INTO helios_service.user_tbl (
            username,
            email,
            password_hash,
            is_active,
            created_at,
            updated_at
        ) VALUES (
            l_username,
            l_email,
            l_password_hash,
            pi_is_active,
            CURRENT_TIMESTAMP,
            CURRENT_TIMESTAMP
        )
        RETURNING user_id INTO l_user_id;

        pkg_user_activity.p_log_activity(
            pi_user_id       => l_user_id,
            pi_activity_type => pkg_user_activity_const.gc_act_register
        );

        IF TRIM(pi_role_name) IS NOT NULL THEN
            pkg_role.p_assign_role(
                pi_username  => l_username,
                pi_role_name => pi_role_name,
                pi_commit    => FALSE
            );
        END IF;

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log_info(
            p_text  => 'Registered user ' || l_username || ' (user_id=' || l_user_id || ')',
            p_scope => lc_scope
        );
        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_user_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to register user', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_register_user;

    -- ------------------------------------------------------------------------
    -- 4. FUNCTION f_verify_credentials
    -- ------------------------------------------------------------------------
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
    ) RETURN BOOLEAN IS
        lc_scope        CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_verify_credentials';
        l_params        logger.tab_param;
        l_username      t_username := LOWER(TRIM(pi_username));
        l_user_id       t_user_id;
        l_password_hash t_password_hash;
        l_is_active     t_is_active;
        l_is_valid      BOOLEAN := FALSE;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_username IS NULL OR pi_password IS NULL THEN
            logger.log(p_text => 'END', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        BEGIN
            SELECT user_id,
                   password_hash,
                   is_active
              INTO l_user_id,
                   l_password_hash,
                   l_is_active
              FROM helios_service.user_tbl
             WHERE username = l_username;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                logger.log_warn(p_text => 'Authentication failed: unknown username', p_scope => lc_scope, p_params => l_params);
                RETURN FALSE;
        END;

        IF NOT l_is_active THEN
            pkg_user_activity.p_log_activity_autonomous(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_login_failed
            );
            logger.log_warn(p_text => 'Authentication blocked: account inactive', p_scope => lc_scope, p_params => l_params);
            RETURN FALSE;
        END IF;

        l_is_valid := f_verify_password(
            pi_password    => pi_password,
            pi_stored_hash => l_password_hash
        );

        IF l_is_valid THEN
            pkg_user_activity.p_log_activity_autonomous(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_login_success
            );
            logger.log_info(p_text => 'Authentication succeeded for user: ' || l_username, p_scope => lc_scope);
        ELSE
            pkg_user_activity.p_log_activity_autonomous(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_login_failed
            );
            logger.log_warn(p_text => 'Authentication failed: invalid password', p_scope => lc_scope, p_params => l_params);
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_is_valid;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Unexpected error during credential verification', p_scope => lc_scope, p_params => l_params);
            RETURN FALSE;
    END f_verify_credentials;

    -- ------------------------------------------------------------------------
    -- 5. FUNCTION f_authenticate (Oracle APEX Custom Authentication Scheme)
    -- ------------------------------------------------------------------------
    /**
     * Oracle APEX Custom Authentication Scheme entrypoint.
     * Uses APEX-mandated parameter names (p_username, p_password) and delegates
     * to f_verify_credentials.
     *
     * @param  p_username Username supplied by Oracle APEX login flow.
     * @param  p_password Password supplied by Oracle APEX login flow.
     * @return TRUE if authentication succeeds, FALSE otherwise.
     */
    FUNCTION f_authenticate(
        p_username IN VARCHAR2,
        p_password IN VARCHAR2
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_authenticate';
    BEGIN
        RETURN f_verify_credentials(
            pi_username => p_username,
            pi_password => p_password
        );
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Unhandled error in APEX authentication entrypoint', p_scope => lc_scope);
            RETURN FALSE;
    END f_authenticate;

    -- ------------------------------------------------------------------------
    -- 6. PROCEDURE p_change_password
    -- ------------------------------------------------------------------------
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
    ) IS
        lc_scope        CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_change_password';
        l_params        logger.tab_param;
        l_username      t_username := LOWER(TRIM(pi_username));
        l_user_id       t_user_id;
        l_stored_hash   t_password_hash;
        l_is_active     t_is_active;
        l_new_hash      t_password_hash;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        BEGIN
            SELECT user_id,
                   password_hash,
                   is_active
              INTO l_user_id,
                   l_stored_hash,
                   l_is_active
              FROM helios_service.user_tbl
             WHERE username = l_username;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(
                    pkg_user_err.gc_err_code_invalid_creds,
                    pkg_user_err.gc_err_msg_invalid_creds
                );
        END;

        IF NOT l_is_active
           OR NOT f_verify_password(pi_password => pi_old_password, pi_stored_hash => l_stored_hash)
        THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_invalid_creds,
                pkg_user_err.gc_err_msg_invalid_creds
            );
        END IF;

        l_new_hash := f_hash_password(pi_password => pi_new_password);

        UPDATE helios_service.user_tbl
           SET password_hash = l_new_hash,
               updated_at    = CURRENT_TIMESTAMP
         WHERE user_id = l_user_id;

        pkg_user_activity.p_log_activity(
            pi_user_id       => l_user_id,
            pi_activity_type => pkg_user_activity_const.gc_act_password_changed
        );

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log_info(p_text => 'Password updated for user: ' || l_username, p_scope => lc_scope);
        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to change password', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_change_password;

    -- ------------------------------------------------------------------------
    -- 7. PROCEDURE p_set_user_active
    -- ------------------------------------------------------------------------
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
    ) IS
        lc_scope   CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_set_user_active';
        l_params   logger.tab_param;
        l_user_id  t_user_id;
        l_act_type pkg_user_activity.t_activity_type;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
        logger.append_param(p_params => l_params, p_name => 'pi_is_active', p_val => pi_is_active);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF pi_is_active IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_err.gc_err_code_invalid_input,
                pkg_user_err.gc_err_msg_invalid_input || 'pi_is_active'
            );
        END IF;

        l_user_id := f_get_user_id(pi_username => pi_username);

        UPDATE helios_service.user_tbl
           SET is_active  = pi_is_active,
               updated_at = CURRENT_TIMESTAMP
         WHERE user_id = l_user_id;

        l_act_type := CASE
            WHEN pi_is_active THEN pkg_user_activity_const.gc_act_account_activated
            ELSE pkg_user_activity_const.gc_act_account_deactivated
        END;

        pkg_user_activity.p_log_activity(
            pi_user_id       => l_user_id,
            pi_activity_type => l_act_type
        );

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log_info(
            p_text  => 'Updated active status for user ' || LOWER(TRIM(pi_username)) || ' to ' || CASE WHEN pi_is_active THEN 'TRUE' ELSE 'FALSE' END,
            p_scope => lc_scope
        );
        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to update user active flag', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_set_user_active;

END pkg_user;
/
