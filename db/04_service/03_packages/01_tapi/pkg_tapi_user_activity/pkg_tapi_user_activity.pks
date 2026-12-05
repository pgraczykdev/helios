CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_user_activity AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_user_activity (Specification)
    -- Description: Table API (TAPI) for USER_ACTIVITY_TBL. The audit log is
    --              append-only by design: the API exposes INSERT only (no
    --              UPDATE/DELETE) to prevent tampering with audit history.
    --              No transaction control; autonomy is decided by the caller.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_activity_id   IS helios_service.user_activity_tbl.activity_id%TYPE;
    SUBTYPE t_user_id       IS helios_service.user_activity_tbl.user_id%TYPE;
    SUBTYPE t_activity_type IS helios_service.user_activity_tbl.activity_type%TYPE;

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
    );

END pkg_tapi_user_activity;
/
