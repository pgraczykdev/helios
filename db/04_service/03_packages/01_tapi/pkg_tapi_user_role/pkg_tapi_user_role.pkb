CREATE OR REPLACE PACKAGE BODY helios_service.pkg_tapi_user_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_tapi_user_role
    -- Description: Implementation of the USER_ROLE_TBL Table API.
    -- Logging: No START/END tracing (thin data access). Unexpected errors are
    --          logged with input parameters in WHEN OTHERS and re-raised.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_exists
    -- ------------------------------------------------------------------------
    /**
     * Checks whether the given user-to-role assignment exists.
     *
     * @param  pi_user_id Target USER_ID.
     * @param  pi_role_id Target ROLE_ID.
     * @return TRUE if the assignment exists, FALSE otherwise.
     */
    FUNCTION f_exists(
        pi_user_id IN t_user_id,
        pi_role_id IN t_role_id
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_exists';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.user_role_tbl
             WHERE 1=1
               AND user_id = pi_user_id
               AND role_id = pi_role_id
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_role_id', p_val => pi_role_id);
            logger.log_error(p_text => 'Failed to check user role assignment existence', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_exists;

    -- ------------------------------------------------------------------------
    -- 2. PROCEDURE p_ins
    -- ------------------------------------------------------------------------
    /**
     * Inserts a user-to-role assignment. Audit timestamps are populated by
     * DEFAULT ON NULL column defaults.
     *
     * @param  pi_user_id Target USER_ID.
     * @param  pi_role_id Target ROLE_ID.
     * @throws ORA-00001 If the assignment already exists (unique constraint).
     */
    PROCEDURE p_ins(
        pi_user_id IN t_user_id,
        pi_role_id IN t_role_id
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_ins';
        l_params logger.tab_param;
    BEGIN
        INSERT INTO helios_service.user_role_tbl (
            user_id,
            role_id
        ) VALUES (
            pi_user_id,
            pi_role_id
        );
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_role_id', p_val => pi_role_id);
            logger.log_error(p_text => 'Failed to insert user role assignment', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_ins;

    -- ------------------------------------------------------------------------
    -- 3. PROCEDURE p_del
    -- ------------------------------------------------------------------------
    /**
     * Deletes a user-to-role assignment. Logs a warning (no exception)
     * if the assignment does not exist.
     *
     * @param  pi_user_id Target USER_ID.
     * @param  pi_role_id Target ROLE_ID.
     */
    PROCEDURE p_del(
        pi_user_id IN t_user_id,
        pi_role_id IN t_role_id
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_del';
        l_params logger.tab_param;
    BEGIN
        DELETE FROM helios_service.user_role_tbl
         WHERE 1=1
           AND user_id = pi_user_id
           AND role_id = pi_role_id;

        IF SQL%ROWCOUNT = 0 THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_role_id', p_val => pi_role_id);
            logger.log_warn(p_text => 'Delete matched no user role assignment', p_scope => lc_scope, p_params => l_params);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_role_id', p_val => pi_role_id);
            logger.log_error(p_text => 'Failed to delete user role assignment', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_del;

    -- ------------------------------------------------------------------------
    -- 4. FUNCTION f_active_user_has_role
    -- ------------------------------------------------------------------------
    /**
     * Checks via V_USER_ROLE whether an active user holds the given role.
     *
     * @param  pi_username  Normalized username.
     * @param  pi_role_name Normalized role name.
     * @return TRUE if the user is active and holds the role, FALSE otherwise.
     */
    FUNCTION f_active_user_has_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_active_user_has_role';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.v_user_role
             WHERE 1=1
               AND username  = pi_username
               AND role_name = pi_role_name
               AND is_active = TRUE
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
            logger.log_error(p_text => 'Failed to check active user role membership', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_active_user_has_role;

    -- ------------------------------------------------------------------------
    -- 5. FUNCTION f_active_user_has_min_role_level
    -- ------------------------------------------------------------------------
    /**
     * Checks via V_USER_ROLE whether an active user holds at least the given role level.
     *
     * @param  pi_username   Normalized username.
     * @param  pi_role_level Level of the role.
     * @return TRUE if the user is active and holds a role at least at the given level, FALSE otherwise.
     */
    FUNCTION f_active_user_has_min_role_level(
        pi_username   IN t_username,
        pi_role_level IN t_role_level
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_active_user_has_min_role_level';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.v_user_role
             WHERE 1=1
               AND username   =  pi_username
               AND role_level <= pi_role_level
               AND is_active  =  TRUE
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => pi_username);
            logger.append_param(p_params => l_params, p_name => 'pi_role_level', p_val => pi_role_level);
            logger.log_error(p_text => 'Failed to check active user role membership by minimum role level', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_active_user_has_min_role_level;

END pkg_tapi_user_role;
/
