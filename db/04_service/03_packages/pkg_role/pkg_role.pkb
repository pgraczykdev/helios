CREATE OR REPLACE PACKAGE BODY helios_service.pkg_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_role
    -- Description: Implementation of RBAC role management, role assignment,
    --              revocation, and active user authorization checks.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, native Oracle 23ai/26ai SQL BOOLEAN,
    --            Enterprise Logger instrumentation.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Lookup user_id by username
    -- ------------------------------------------------------------------------
    /**
     * Resolves USER_ID for a normalized username or raises e_user_not_found.
     *
     * @param  pi_username Username (normalized case-insensitively).
     * @return Matching USER_ID from USER_TBL.
     * @throws -20122 If no matching user exists.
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
                pkg_role_err.gc_err_code_user_not_found,
                pkg_role_err.gc_err_msg_user_not_found || l_username
            );
    END f_get_user_id;

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_role_exists
    -- ------------------------------------------------------------------------
    /**
     * Checks whether an RBAC role with the given name exists.
     *
     * @param  pi_role_name Role name to check (matched case-insensitively).
     * @return TRUE if the role exists in ROLE_TBL, FALSE otherwise.
     */
    FUNCTION f_role_exists(
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN IS
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
        l_exists    BOOLEAN     := FALSE;
    BEGIN
        IF l_role_name IS NULL THEN
            RETURN FALSE;
        END IF;

        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.role_tbl
             WHERE role_name = l_role_name
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    END f_role_exists;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_get_role_id
    -- ------------------------------------------------------------------------
    /**
     * Resolves the surrogate primary key (ROLE_ID) for a role name.
     *
     * @param  pi_role_name Role name to look up (normalized to uppercase).
     * @return Matching ROLE_ID from ROLE_TBL.
     * @throws -20121 If no role with the given name exists.
     */
    FUNCTION f_get_role_id(
        pi_role_name IN t_role_name
    ) RETURN t_role_id IS
        l_role_id   t_role_id;
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
    BEGIN
        SELECT role_id
          INTO l_role_id
          FROM helios_service.role_tbl
         WHERE role_name = l_role_name;

        RETURN l_role_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_role_err.gc_err_code_role_not_found,
                pkg_role_err.gc_err_msg_role_not_found || l_role_name
            );
    END f_get_role_id;

    -- ------------------------------------------------------------------------
    -- 3. PROCEDURE p_ensure_role
    -- ------------------------------------------------------------------------
    /**
     * Idempotently creates an RBAC role in ROLE_TBL if it does not already exist.
     *
     * @param  pi_role_name Role name (normalized to uppercase, e.g. ADMIN, VIEWER).
     * @param  pi_commit    Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20120 If pi_role_name is NULL or blank.
     */
    PROCEDURE p_ensure_role(
        pi_role_name IN t_role_name,
        pi_commit    IN BOOLEAN DEFAULT TRUE
    ) IS
        lc_scope    CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_ensure_role';
        l_params    logger.tab_param;
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_role_name IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_role_err.gc_err_code_invalid_input,
                pkg_role_err.gc_err_msg_invalid_input || 'pi_role_name'
            );
        END IF;

        MERGE INTO helios_service.role_tbl tgt
        USING (SELECT l_role_name AS role_name FROM dual) src
           ON (tgt.role_name = src.role_name)
         WHEN NOT MATCHED THEN
            INSERT (role_name, created_at, updated_at)
            VALUES (src.role_name, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to ensure role', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_ensure_role;

    -- ------------------------------------------------------------------------
    -- 4. PROCEDURE p_assign_role
    -- ------------------------------------------------------------------------
    /**
     * Idempotently assigns an existing RBAC role to a user and logs ROLE_GRANTED.
     *
     * @param  pi_username  Username of the target account.
     * @param  pi_role_name Role name to assign (matched case-insensitively).
     * @param  pi_commit    Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20121 If role does not exist.
     * @throws -20122 If user does not exist.
     */
    PROCEDURE p_assign_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name,
        pi_commit    IN BOOLEAN DEFAULT TRUE
    ) IS
        lc_scope  CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_assign_role';
        l_params  logger.tab_param;
        l_user_id t_user_id;
        l_role_id t_role_id;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        l_user_id := f_get_user_id(pi_username => pi_username);
        l_role_id := f_get_role_id(pi_role_name => pi_role_name);

        MERGE INTO helios_service.user_role_tbl tgt
        USING (SELECT l_user_id AS user_id, l_role_id AS role_id FROM dual) src
           ON (tgt.user_id = src.user_id AND tgt.role_id = src.role_id)
         WHEN NOT MATCHED THEN
            INSERT (user_id, role_id, created_at, updated_at)
            VALUES (src.user_id, src.role_id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

        IF SQL%ROWCOUNT > 0 THEN
            pkg_user_activity.p_log_activity(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_role_granted
            );
            logger.log_info(
                p_text  => 'Assigned role ' || UPPER(TRIM(pi_role_name)) || ' to user ' || LOWER(TRIM(pi_username)),
                p_scope => lc_scope
            );
        END IF;

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to assign role', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_assign_role;

    -- ------------------------------------------------------------------------
    -- 5. PROCEDURE p_revoke_role
    -- ------------------------------------------------------------------------
    /**
     * Revokes an RBAC role from a user and logs ROLE_REVOKED if present.
     *
     * @param  pi_username  Username of the target account.
     * @param  pi_role_name Role name to revoke (matched case-insensitively).
     * @param  pi_commit    Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20121 If role does not exist.
     * @throws -20122 If user does not exist.
     */
    PROCEDURE p_revoke_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name,
        pi_commit    IN BOOLEAN DEFAULT TRUE
    ) IS
        lc_scope  CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_revoke_role';
        l_params  logger.tab_param;
        l_user_id t_user_id;
        l_role_id t_role_id;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        l_user_id := f_get_user_id(pi_username => pi_username);
        l_role_id := f_get_role_id(pi_role_name => pi_role_name);

        DELETE FROM helios_service.user_role_tbl
         WHERE user_id = l_user_id
           AND role_id = l_role_id;

        IF SQL%ROWCOUNT > 0 THEN
            pkg_user_activity.p_log_activity(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_role_revoked
            );
            logger.log_info(
                p_text  => 'Revoked role ' || UPPER(TRIM(pi_role_name)) || ' from user ' || LOWER(TRIM(pi_username)),
                p_scope => lc_scope
            );
        END IF;

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to revoke role', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_revoke_role;

    -- ------------------------------------------------------------------------
    -- 6. FUNCTION f_has_role
    -- ------------------------------------------------------------------------
    /**
     * Checks whether an active user holds the specified RBAC role.
     *
     * @param  pi_username  Username (matched case-insensitively, e.g. :APP_USER).
     * @param  pi_role_name Role name (matched case-insensitively, e.g. ADMIN).
     * @return TRUE if the user is active and holds the role, FALSE otherwise.
     */
    FUNCTION f_has_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN IS
        lc_scope    CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_has_role';
        l_params    logger.tab_param;
        l_username  t_username  := LOWER(TRIM(pi_username));
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
        l_has_role  BOOLEAN     := FALSE;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_username IS NULL OR l_role_name IS NULL THEN
            logger.log(p_text => 'END', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_tbl u
              JOIN helios_service.user_role_tbl ur
                ON ur.user_id = u.user_id
              JOIN helios_service.role_tbl r
                ON r.role_id = ur.role_id
             WHERE u.username  = l_username
               AND u.is_active = TRUE
               AND r.role_name = l_role_name
        ) THEN TRUE ELSE FALSE END
          INTO l_has_role
          FROM dual;

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_has_role;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to evaluate user role membership', p_scope => lc_scope, p_params => l_params);
            RETURN FALSE;
    END f_has_role;

END pkg_role;
/
