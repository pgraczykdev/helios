CREATE OR REPLACE PACKAGE BODY helios_service.pkg_tapi_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_tapi_role
    -- Description: Implementation of the ROLE_TBL Table API.
    -- Logging: No START/END tracing (thin data access). Unexpected errors are
    --          logged with input parameters in WHEN OTHERS and re-raised.
    --          Expected "not found" outcomes are raised without logging.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_get_id_by_name
    -- ------------------------------------------------------------------------
    /**
     * Returns the ROLE_ID for an exact role name match.
     *
     * @param  pi_role_name Normalized role name.
     * @return Matching ROLE_ID.
     * @throws -20185 If no role with the given name exists.
     */
    FUNCTION f_get_id_by_name(
        pi_role_name IN t_role_name
    ) RETURN t_role_id IS
        lc_scope  CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_get_id_by_name';
        l_params  logger.tab_param;
        l_role_id t_role_id;
    BEGIN
        SELECT role_id
          INTO l_role_id
          FROM helios_service.role_tbl
         WHERE 1=1
           AND role_name = pi_role_name;

        RETURN l_role_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_tapi_role_err.gc_err_code_role_not_found,
                pkg_tapi_role_err.gc_err_msg_role_not_found || pi_role_name
            );
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
            logger.log_error(p_text => 'Failed to resolve role_id by name', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_get_id_by_name;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_get_level_by_name
    -- ------------------------------------------------------------------------
    /**
     * Returns the ROLE_LEVEL for an exact role name match.
     *
     * @param  pi_role_name Normalized role name.
     * @return Matching ROLE_LEVEL.
     * @throws -20185 If no role with the given name exists.
     */
    FUNCTION f_get_level_by_name(
        pi_role_name IN t_role_name
    ) RETURN t_role_level IS
        lc_scope     CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_get_level_by_name';
        l_params     logger.tab_param;
        l_role_level t_role_level;
    BEGIN
        SELECT role_level
          INTO l_role_level
          FROM helios_service.role_tbl
         WHERE 1=1
           AND role_name = pi_role_name;

        RETURN l_role_level;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                pkg_tapi_role_err.gc_err_code_role_not_found,
                pkg_tapi_role_err.gc_err_msg_role_not_found || pi_role_name
            );
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
            logger.log_error(p_text => 'Failed to resolve role_level by name', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_get_level_by_name;

    -- ------------------------------------------------------------------------
    -- 3. FUNCTION f_exists_name
    -- ------------------------------------------------------------------------
    /**
     * Checks whether a role with the given name exists.
     *
     * @param  pi_role_name Normalized role name.
     * @return TRUE if the role exists, FALSE otherwise.
     */
    FUNCTION f_exists_name(
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_exists_name';
        l_params logger.tab_param;
        l_exists BOOLEAN := FALSE;
    BEGIN
        SELECT CASE WHEN EXISTS (
            SELECT 1
              FROM helios_service.role_tbl
             WHERE 1=1
               AND role_name = pi_role_name
        ) THEN TRUE ELSE FALSE END
          INTO l_exists
          FROM dual;

        RETURN l_exists;
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
            logger.log_error(p_text => 'Failed to check role existence', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END f_exists_name;

    -- ------------------------------------------------------------------------
    -- 4. PROCEDURE p_ins
    -- ------------------------------------------------------------------------
    /**
     * Inserts a new role. Audit timestamps are populated by DEFAULT ON NULL
     * column defaults. Idempotency is the caller's decision (check
     * f_exists_name first).
     *
     * @param  pi_role_name  Normalized role name.
     * @param  pi_role_level Role level.
     * @throws ORA-00001 If the role name violates the unique constraint.
     */
    PROCEDURE p_ins(
        pi_role_name  IN t_role_name,
        pi_role_level IN t_role_level
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_ins';
        l_params logger.tab_param;
    BEGIN
        INSERT INTO helios_service.role_tbl (
            role_name,
            role_level
        ) VALUES (
            pi_role_name,
            pi_role_level
        );
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_role_name', p_val => pi_role_name);
            logger.append_param(p_params => l_params, p_name => 'pi_role_level', p_val => pi_role_level);
            logger.log_error(p_text => 'Failed to insert role', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_ins;

END pkg_tapi_role;
/
