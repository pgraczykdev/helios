CREATE OR REPLACE PACKAGE BODY helios_service.pkg_tapi_user_activity AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_tapi_user_activity
    -- Description: Implementation of the append-only USER_ACTIVITY_TBL TAPI.
    -- Logging: No START/END tracing (thin data access). Unexpected errors are
    --          logged with input parameters in WHEN OTHERS and re-raised.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- 1. PROCEDURE p_ins
    -- ------------------------------------------------------------------------
    /**
     * Appends an activity event. ACTIVITY_TIMESTAMP is populated by the
     * DEFAULT ON NULL column default.
     *
     * @param  pi_user_id       Target USER_ID.
     * @param  pi_activity_type Normalized activity event type.
     * @throws ORA-02291 If pi_user_id does not reference an existing user.
     */
    PROCEDURE p_ins(
        pi_user_id       IN t_user_id,
        pi_activity_type IN t_activity_type
    ) IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_ins';
        l_params logger.tab_param;
    BEGIN
        INSERT INTO helios_service.user_activity_tbl (
            user_id,
            activity_type
        ) VALUES (
            pi_user_id,
            pi_activity_type
        );
    EXCEPTION
        WHEN OTHERS THEN
            logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
            logger.append_param(p_params => l_params, p_name => 'pi_activity_type', p_val => pi_activity_type);
            logger.log_error(p_text => 'Failed to insert user activity', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_ins;

END pkg_tapi_user_activity;
/
