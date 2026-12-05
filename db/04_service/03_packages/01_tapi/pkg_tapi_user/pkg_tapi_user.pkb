CREATE OR REPLACE PACKAGE BODY helios_service.pkg_tapi_user AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_tapi_user
    -- Description: Implementation of the USER_TBL Table API.
    -- Logging: No START/END tracing (thin data access). Unexpected errors are
    --          logged with input parameters in WHEN OTHERS and re-raised.
    --          Lookups raise "not found" without logging; UPDATEs that match
    --          no row log a warning instead of raising.
    -- Security: Password hashes are NEVER written to Logger.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_get_row_by_username
    -- ------------------------------------------------------------------------
    /**
     * Returns the full USER_TBL row for an exact username match.
     *
     * @param  pi_username Normalized username.
     * @return USER_TBL row.
     * @throws -20180 If no user with the given username exists.
     */
    FUNCTION f_get_row_by_username(
        pi_username IN t_username
    ) RETURN t_row IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_get_row_by_username';
        l_params logger.tab_param;
        l_row    t_row;
    BEGIN
        SELECT *
          INTO l_row
          FROM helios_service.user_tbl
         WHERE 1=1
           AND username = pi_username;

        RETURN l_row;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_tapi_user_err.gc_err_code_user_not_found,
                pkg_tapi_user_err.gc_err_msg_user_not_found || pi_username
            );
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.log_error(p_text => 'Failed to read user row by username', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_get_row_by_username;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_get_id_by_username
    -- ------------------------------------------------------------------------
    /**
     * Returns the USER_ID for an exact username match.
     *
     * @param  pi_username Normalized username.
     * @return Matching USER_ID.
     * @throws -20180 If no user with the given username exists.
     */
    FUNCTION f_get_id_by_username(
        pi_username IN t_username
    ) RETURN t_user_id IS
        lc_scope  CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_get_id_by_username';
        l_params  logger.tab_param;
        l_user_id t_user_id;
    BEGIN
        SELECT user_id
          INTO l_user_id
          FROM helios_service.user_tbl
         WHERE 1=1
           AND username = pi_username;

        RETURN l_user_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_tapi_user_err.gc_err_code_user_not_found,
                pkg_tapi_user_err.gc_err_msg_user_not_found || pi_username
            );
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.log_error(p_text => 'Failed to resolve user_id by username', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_get_id_by_username;

    -- ------------------------------------------------------------------------
    -- 3. FUNCTION f_exists_username
    -- ------------------------------------------------------------------------
    /**
     * Checks whether a user with the given username exists.
     *
     * @param  pi_username Normalized username.
     * @return TRUE if the username exists, FALSE otherwise.
     */
    FUNCTION f_exists_username(
        pi_username IN t_username
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_exists_username';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_tbl
             WHERE 1=1
               AND username = pi_username
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.log_error(p_text => 'Failed to check username existence', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_exists_username;

    -- ------------------------------------------------------------------------
    -- 4. FUNCTION f_exists_email
    -- ------------------------------------------------------------------------
    /**
     * Checks whether a user with the given email address exists.
     *
     * @param  pi_email Normalized email address.
     * @return TRUE if the email exists, FALSE otherwise.
     */
    FUNCTION f_exists_email(
        pi_email IN t_email
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_exists_email';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_tbl
             WHERE 1=1
               AND email = pi_email
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_email', p_val => pi_email);
            logger.log_error(p_text => 'Failed to check email existence', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_exists_email;

    -- ------------------------------------------------------------------------
    -- 5. FUNCTION f_ins
    -- ------------------------------------------------------------------------
    /**
     * Inserts a new USER_TBL row. Audit timestamps are populated by
     * DEFAULT ON NULL column defaults.
     *
     * @param  pi_username      Normalized unique username.
     * @param  pi_email         Normalized unique email address.
     * @param  pi_password_hash Self-contained PBKDF2 hash string.
     * @param  pi_is_active     Initial active flag (NULL falls back to the column default FALSE).
     * @return Generated USER_ID.
     * @throws ORA-00001 If username or email violates a unique constraint.
     */
    FUNCTION f_ins(
        pi_username      IN t_username,
        pi_email         IN t_email,
        pi_password_hash IN t_password_hash,
        pi_is_active     IN t_is_active
    ) RETURN t_user_id IS
        lc_scope  CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_ins';
        l_params  logger.tab_param;
        l_user_id t_user_id;
    BEGIN
        INSERT INTO helios_service.user_tbl (
            username,
            email,
            password_hash,
            is_active
        ) VALUES (
            pi_username,
            pi_email,
            pi_password_hash,
            pi_is_active
        )
        RETURNING user_id INTO l_user_id;

        RETURN l_user_id;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.append_param(p_params => l_params, p_name => 'pi_email', p_val => pi_email);
            logger.append_param(p_params => l_params, p_name => 'pi_is_active', p_val => pi_is_active);
            logger.log_error(p_text => 'Failed to insert user row', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_ins;

    -- ------------------------------------------------------------------------
    -- 6. PROCEDURE p_upd_password_hash
    -- ------------------------------------------------------------------------
    /**
     * Updates the stored password hash and refreshes UPDATED_AT.
     * Logs a warning (no exception) if no row matches pi_user_id.
     *
     * @param  pi_user_id       Target USER_ID.
     * @param  pi_password_hash New self-contained PBKDF2 hash string.
     */
    PROCEDURE p_upd_password_hash(
        pi_user_id       IN t_user_id,
        pi_password_hash IN t_password_hash
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_upd_password_hash';
        l_params logger.tab_param;
    BEGIN
        UPDATE helios_service.user_tbl
           SET password_hash = pi_password_hash,
               updated_at    = CURRENT_TIMESTAMP
         WHERE 1=1
           AND user_id = pi_user_id;

        IF SQL%ROWCOUNT = 0 THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.log_warn(p_text => 'Password hash update matched no user row', p_scope => lc_scope, p_params => l_params);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.log_error(p_text => 'Failed to update password hash', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_upd_password_hash;

    -- ------------------------------------------------------------------------
    -- 7. PROCEDURE p_upd_is_active
    -- ------------------------------------------------------------------------
    /**
     * Updates the account active flag and refreshes UPDATED_AT.
     * Logs a warning (no exception) if no row matches pi_user_id.
     *
     * @param  pi_user_id   Target USER_ID.
     * @param  pi_is_active New active flag.
     */
    PROCEDURE p_upd_is_active(
        pi_user_id   IN t_user_id,
        pi_is_active IN t_is_active
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_upd_is_active';
        l_params logger.tab_param;
    BEGIN
        UPDATE helios_service.user_tbl
           SET is_active  = pi_is_active,
               updated_at = CURRENT_TIMESTAMP
         WHERE 1=1
           AND user_id = pi_user_id;

        IF SQL%ROWCOUNT = 0 THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_is_active', p_val => pi_is_active);
            logger.log_warn(p_text => 'Active flag update matched no user row', p_scope => lc_scope, p_params => l_params);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_is_active', p_val => pi_is_active);
            logger.log_error(p_text => 'Failed to update user active flag', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_upd_is_active;

END pkg_tapi_user;
/
