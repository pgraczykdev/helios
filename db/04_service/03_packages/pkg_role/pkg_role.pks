CREATE OR REPLACE PACKAGE helios_service.pkg_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role (Specification)
    -- Description: Role-Based Access Control (RBAC) management package for
    --              creating roles, assigning/revoking user roles, and checking
    --              active user role membership for Oracle APEX Authorization.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, Enterprise Logger instrumentation.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_role_id   IS helios_service.role_tbl.role_id%TYPE;
    SUBTYPE t_role_name IS helios_service.role_tbl.role_name%TYPE;
    SUBTYPE t_user_id   IS helios_service.user_tbl.user_id%TYPE;
    SUBTYPE t_username  IS helios_service.user_tbl.username%TYPE;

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
     * @throws -20121 If no role with the given name exists.
     */
    FUNCTION f_get_role_id(
        pi_role_name IN t_role_name
    ) RETURN t_role_id;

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
    );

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
    );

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

END pkg_role;
/
