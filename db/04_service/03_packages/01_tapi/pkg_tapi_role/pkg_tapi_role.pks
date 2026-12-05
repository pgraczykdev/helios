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
     * @throws ORA-00001 If the role name violates the unique constraint.
     */
    PROCEDURE p_ins(
        pi_role_name IN t_role_name
    );

END pkg_tapi_role;
/
