CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_role AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_role (Specification)
    -- Description: Table API (TAPI) for ROLE_TBL. Pure data access with no
    --              business rules, no input normalization and no transaction
    --              control. Callers pass already-normalized role names
    --              (uppercase, trimmed).
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_role_id   IS helios_service.role_tbl.role_id%TYPE;
    SUBTYPE t_role_name IS helios_service.role_tbl.role_name%TYPE;
    SUBTYPE t_role_level IS helios_service.role_tbl.role_level%TYPE;

    /**
     * Returns the ROLE_ID for an exact role name match.
     *
     * @param  pi_role_name Normalized role name.
     * @return Matching ROLE_ID.
     * @throws -20185 If no role with the given name exists.
     */
    FUNCTION f_get_id_by_name(
        pi_role_name IN t_role_name
    ) RETURN t_role_id;

    /**
     * Returns the ROLE_LEVEL for an exact role name match.
     *
     * @param  pi_role_name Normalized role name.
     * @return Matching ROLE_LEVEL.
     * @throws -20185 If no role with the given name exists.
     */
    FUNCTION f_get_level_by_name(
        pi_role_name IN t_role_name
    ) RETURN t_role_level;

    /**
     * Checks whether a role with the given name exists.
     *
     * @param  pi_role_name Normalized role name.
     * @return TRUE if the role exists, FALSE otherwise.
     */
    FUNCTION f_exists_name(
        pi_role_name IN t_role_name
    ) RETURN BOOLEAN;

    /**
     * Inserts a new role. Audit timestamps are populated by DEFAULT ON NULL
     * column defaults. Idempotency is the caller's decision (check
     * f_exists_name first).
     *
     * @param  pi_role_name Normalized role name.
     * @param  pi_role_level Role level.
     * @throws ORA-00001 If the role name violates the unique constraint.
     */
    PROCEDURE p_ins(
        pi_role_name  IN t_role_name,
        pi_role_level IN t_role_level
    );

END pkg_tapi_role;
/
