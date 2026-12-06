CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_user_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_user_role (Specification)
    -- Description: Table API (TAPI) for USER_ROLE_TBL and its read model
    --              V_USER_ROLE. Simple data operations only: no business
    --              rules (e.g. idempotency), no input normalization and no
    --              transaction control.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_user_role_id IS helios_service.user_role_tbl.user_role_id%TYPE;
    SUBTYPE t_user_id      IS helios_service.user_role_tbl.user_id%TYPE;
    SUBTYPE t_role_id      IS helios_service.user_role_tbl.role_id%TYPE;
    SUBTYPE t_username     IS helios_service.v_user_role.username%TYPE;
    SUBTYPE t_role_name    IS helios_service.v_user_role.role_name%TYPE;
    SUBTYPE t_role_level   IS helios_service.v_user_role.role_level%TYPE;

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
    ) RETURN BOOLEAN;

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
    );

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
    );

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
    ) RETURN BOOLEAN;

    /**
     * Checks via V_USER_ROLE whether an active user holds at least the given role level.
     *
     * @param  pi_username   Normalized username.
     * @param  pi_role_level Role level to check.
     * @return TRUE if the user is active and holds at least the role level, FALSE otherwise.
     */
    FUNCTION f_active_user_has_min_role_level(
        pi_username   IN t_username,
        pi_role_level IN t_role_level
    ) RETURN BOOLEAN;

END pkg_tapi_user_role;
/
