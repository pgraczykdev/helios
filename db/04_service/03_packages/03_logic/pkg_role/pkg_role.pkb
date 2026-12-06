CREATE OR REPLACE PACKAGE BODY helios_service.pkg_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_role
    -- Description: Implementation of RBAC role management, role assignment,
    --              revocation, and active user authorization checks.
    --              Contains no SQL: all data access is delegated to
    --              pkg_tapi_role, pkg_tapi_user_role and pkg_tapi_user.
    --              Owns input normalization (role names UPPER, usernames LOWER).
    -- Transactions: No COMMIT/ROLLBACK. The caller owns the transaction.
    --              Multi-DML subprograms are all-or-nothing via SAVEPOINT.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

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
    BEGIN
        IF l_role_name IS NULL THEN
            RETURN FALSE;
        END IF;

        RETURN pkg_tapi_role.f_exists_name(pi_role_name => l_role_name);
    END f_role_exists;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_get_role_id
    -- ------------------------------------------------------------------------
    /**
     * Resolves the surrogate primary key (ROLE_ID) for a role name.
     *
     * @param  pi_role_name Role name to look up (normalized to uppercase).
     * @return Matching ROLE_ID from ROLE_TBL.
     * @throws -20185 If no role with the given name exists (pkg_tapi_role_err.e_role_not_found).
     */
    FUNCTION f_get_role_id(
        pi_role_name IN t_role_name
    ) RETURN t_role_id IS
    BEGIN
        RETURN pkg_tapi_role.f_get_id_by_name(pi_role_name => UPPER(TRIM(pi_role_name)));
    END f_get_role_id;

    -- ------------------------------------------------------------------------
    -- 3. PROCEDURE p_ensure_role
    -- ------------------------------------------------------------------------
    /**
     * Idempotently creates an RBAC role in ROLE_TBL if it does not already exist.
     *
     * @param  pi_role_name  Role name (normalized to uppercase, e.g. ADMIN, VIEWER).
     * @param  pi_role_level Role level.
     * @throws -20120 If pi_role_name is NULL or blank.
     * @throws -20120 If pi_role_level is NULL.
     */
    PROCEDURE p_ensure_role(
        pi_role_name  IN t_role_name,
        pi_role_level IN t_role_level
    ) IS
        lc_scope    CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_ensure_role';
        l_params    logger.tab_param;
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.append_param(p_params => l_params, p_name => 'pi_role_level', p_val => pi_role_level);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_role_name IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_role_err.gc_err_code_invalid_input,
                pkg_role_err.gc_err_msg_invalid_input || 'pi_role_name'
            );
        END IF;

        IF pi_role_level IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_role_err.gc_err_code_invalid_input,
                pkg_role_err.gc_err_msg_invalid_input || 'pi_role_level'
            );
        END IF;

        IF NOT pkg_tapi_role.f_exists_name(pi_role_name => l_role_name) THEN
            pkg_tapi_role.p_ins(
                pi_role_name  => l_role_name,
                pi_role_level => pi_role_level
            );
            logger.log_info(p_text => 'Created role ' || l_role_name, p_scope => lc_scope);
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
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
     * @throws -20185 If role does not exist (pkg_tapi_role_err.e_role_not_found).
     * @throws -20180 If user does not exist (pkg_tapi_user_err.e_user_not_found).
     */
    PROCEDURE p_assign_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) IS
        lc_scope    CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_assign_role';
        l_params    logger.tab_param;
        l_username  t_username  := LOWER(TRIM(pi_username));
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
        l_user_id   t_user_id;
        l_role_id   t_role_id;
    BEGIN
        SAVEPOINT sp_assign_role;

        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        l_user_id := pkg_tapi_user.f_get_id_by_username(pi_username => l_username);
        l_role_id := pkg_tapi_role.f_get_id_by_name(pi_role_name => l_role_name);

        IF NOT pkg_tapi_user_role.f_exists(pi_user_id => l_user_id, pi_role_id => l_role_id) THEN
            pkg_tapi_user_role.p_ins(
                pi_user_id => l_user_id,
                pi_role_id => l_role_id
            );

            pkg_user_activity.p_log_activity(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_role_granted
            );
            logger.log_info(
                p_text  => 'Assigned role ' || l_role_name || ' to user ' || l_username,
                p_scope => lc_scope
            );
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_assign_role;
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
     * @throws -20185 If role does not exist (pkg_tapi_role_err.e_role_not_found).
     * @throws -20180 If user does not exist (pkg_tapi_user_err.e_user_not_found).
     */
    PROCEDURE p_revoke_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) IS
        lc_scope    CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_revoke_role';
        l_params    logger.tab_param;
        l_username  t_username  := LOWER(TRIM(pi_username));
        l_role_name t_role_name := UPPER(TRIM(pi_role_name));
        l_user_id   t_user_id;
        l_role_id   t_role_id;
    BEGIN
        SAVEPOINT sp_revoke_role;

        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        l_user_id := pkg_tapi_user.f_get_id_by_username(pi_username => l_username);
        l_role_id := pkg_tapi_role.f_get_id_by_name(pi_role_name => l_role_name);

        IF pkg_tapi_user_role.f_exists(pi_user_id => l_user_id, pi_role_id => l_role_id) THEN
            pkg_tapi_user_role.p_del(pi_user_id => l_user_id, pi_role_id => l_role_id);
            pkg_user_activity.p_log_activity(
                pi_user_id       => l_user_id,
                pi_activity_type => pkg_user_activity_const.gc_act_role_revoked
            );
            logger.log_info(
                p_text  => 'Revoked role ' || l_role_name || ' from user ' || l_username,
                p_scope => lc_scope
            );
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_revoke_role;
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

        l_has_role := pkg_tapi_user_role.f_active_user_has_role(
            pi_username  => l_username,
            pi_role_name => l_role_name
        );

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_has_role;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to evaluate user role membership', p_scope => lc_scope, p_params => l_params);
            RETURN FALSE;
    END f_has_role;

    -- ------------------------------------------------------------------------
    -- 7. FUNCTION f_has_min_role
    -- ------------------------------------------------------------------------
    /**
     * Checks whether an active user holds at least the specified role.
     *
     * @param  pi_username  Username (matched case-insensitively, e.g. :APP_USER).
     * @param  pi_role_name Role name to check.
     * @return TRUE if the user is active and holds at least the role, FALSE otherwise.
     */
    FUNCTION f_has_min_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN IS
        lc_scope           CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_has_min_role';
        l_params           logger.tab_param;
        l_username         t_username  := LOWER(TRIM(pi_username));
        l_role_name        t_role_name := UPPER(TRIM(pi_role_name));
        l_role_level       t_role_level;
        l_has_min_role_lvl BOOLEAN     := FALSE;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => l_role_name);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_username IS NULL OR l_role_name IS NULL THEN
            logger.log(p_text => 'END', p_scope => lc_scope);
            RETURN FALSE;
        END IF;

        l_role_level := pkg_tapi_role.f_get_level_by_name(
            pi_role_name => l_role_name
        );

        l_has_min_role_lvl := pkg_tapi_user_role.f_active_user_has_min_role_level(
            pi_username   => l_username,
            pi_role_level => l_role_level
        );

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN l_has_min_role_lvl;
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to evaluate user role level', p_scope => lc_scope, p_params => l_params);
            RETURN FALSE;
    END f_has_min_role;

END pkg_role;
/
