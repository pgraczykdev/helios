CREATE OR REPLACE PACKAGE helios_service.pkg_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role (Specification)
    -- Description: Role-Based Access Control (RBAC) management package for
    --              creating roles, assigning/revoking user roles, and checking
    --              active user role membership for Oracle APEX Authorization.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_role_id    IS helios_service.role_tbl.role_id%TYPE;
    SUBTYPE t_role_name  IS helios_service.role_tbl.role_name%TYPE;
    SUBTYPE t_user_id    IS helios_service.user_tbl.user_id%TYPE;
    SUBTYPE t_username   IS helios_service.user_tbl.username%TYPE;
    SUBTYPE t_role_level IS helios_service.role_tbl.role_level%TYPE;

    /**
     * Checks whether an RBAC role with the given name exists.
     *
     * @param  pi_role_name Role name to check (matched case-insensitively).
     * @return TRUE if the role exists in ROLE_TBL, FALSE otherwise.
     */
    FUNCTION f_role_exists(
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN;

    /**
     * Resolves the surrogate primary key (ROLE_ID) for a role name.
     *
     * @param  pi_role_name Role name to look up (normalized to uppercase).
     * @return Matching ROLE_ID from ROLE_TBL.
     * @throws -20185 If no role with the given name exists (pkg_tapi_role_err.e_role_not_found).
     */
    FUNCTION f_get_role_id(
        pi_role_name IN t_role_name
    ) RETURN t_role_id;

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
    );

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
    );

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
    );

    /**
     * Checks whether an active user holds the specified RBAC role.
     * Designed for direct use in Oracle APEX Authorization Schemes.
     *
     * @param  pi_username  Username (matched case-insensitively, e.g. :APP_USER).
     * @param  pi_role_name Role name (matched case-insensitively, e.g. ADMIN).
     * @return TRUE if the user is active and holds the role, FALSE otherwise.
     */
    FUNCTION f_has_role(
        pi_username  IN t_username,
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN;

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
    ) RETURN BOOLEAN;

END pkg_role;
/
