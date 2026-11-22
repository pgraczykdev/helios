CREATE OR REPLACE PACKAGE helios_service.pkg_user_activity AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_activity (Specification)
    -- Description: Dedicated TAPI and audit service package for recording user
    --              lifecycle, authentication, and RBAC events in USER_ACTIVITY_TBL.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, Enterprise Logger instrumentation.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_activity_id   IS helios_service.user_activity_tbl.activity_id%TYPE;
    SUBTYPE t_user_id       IS helios_service.user_activity_tbl.user_id%TYPE;
    SUBTYPE t_username      IS helios_service.user_tbl.username%TYPE;
    SUBTYPE t_activity_type IS helios_service.user_activity_tbl.activity_type%TYPE;
    SUBTYPE t_activity_ts   IS helios_service.user_activity_tbl.activity_timestamp%TYPE;

    /**
     * Records a user activity event within the caller's active transaction.
     *
     * @param  pi_user_id       Target user surrogate ID.
     * @param  pi_activity_type Activity event type constant from pkg_user_activity_const.
     * @param  pi_commit        Controls transaction autonomy: TRUE issues COMMIT on success.
     * @throws -20140 If pi_user_id is NULL or pi_activity_type is blank.
     */
    PROCEDURE p_log_activity(
        pi_user_id       IN t_user_id,
        pi_activity_type IN t_activity_type,
        pi_commit        IN BOOLEAN DEFAULT FALSE
    );

    /**
     * Records a user activity event inside an autonomous transaction and commits
     * immediately. Intended for authentication audits (LOGIN_SUCCESS / LOGIN_FAILED)
     * that must persist regardless of caller transaction rollback.
     *
     * @param  pi_user_id       Target user surrogate ID (must already be committed in USER_TBL).
     * @param  pi_activity_type Activity event type constant from pkg_user_activity_const.
     * @throws -20140 If pi_user_id is NULL or pi_activity_type is blank.
     */
    PROCEDURE p_log_activity_autonomous(
        pi_user_id       IN t_user_id,
        pi_activity_type IN t_activity_type
    );

    /**
     * Resolves a user by username and records an activity event (transactionally
     * or autonomously). Convenient entrypoint for Oracle APEX processes using :APP_USER.
     *
     * @param  pi_username      Username (matched case-insensitively).
     * @param  pi_activity_type Activity event type constant from pkg_user_activity_const.
     * @param  pi_autonomous    If TRUE, persists in an autonomous transaction (ignores pi_commit).
     * @param  pi_commit        Controls transaction autonomy when pi_autonomous is FALSE.
     * @throws -20140 If pi_username or pi_activity_type is blank.
     * @throws -20141 If no matching user exists in USER_TBL.
     */
    PROCEDURE p_log_activity_by_username(
        pi_username      IN t_username,
        pi_activity_type IN t_activity_type,
        pi_autonomous    IN BOOLEAN DEFAULT FALSE,
        pi_commit        IN BOOLEAN DEFAULT FALSE
    );

END pkg_user_activity;
/
