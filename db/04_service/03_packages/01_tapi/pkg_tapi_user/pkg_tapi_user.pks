CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_user AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_user (Specification)
    -- Description: Table API (TAPI) for USER_TBL. Pure data access: lookups,
    --              inserts and updates. No business rules, no input
    --              normalization, no transaction control (COMMIT/ROLLBACK).
    --              Callers pass already-normalized values (lowercase, trimmed).
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    -- Anchored Subtypes based on Physical Database Columns
    SUBTYPE t_row           IS helios_service.user_tbl%ROWTYPE;
    SUBTYPE t_user_id       IS helios_service.user_tbl.user_id%TYPE;
    SUBTYPE t_username      IS helios_service.user_tbl.username%TYPE;
    SUBTYPE t_email         IS helios_service.user_tbl.email%TYPE;
    SUBTYPE t_password_hash IS helios_service.user_tbl.password_hash%TYPE;
    SUBTYPE t_is_active     IS helios_service.user_tbl.is_active%TYPE;

    /**
     * Returns the full USER_TBL row for an exact username match.
     *
     * @param  pi_username Normalized username.
     * @return USER_TBL row.
     * @throws -20180 If no user with the given username exists.
     */
    FUNCTION f_get_row_by_username(
        pi_username IN t_username
    ) RETURN t_row;

    /**
     * Returns the USER_ID for an exact username match.
     *
     * @param  pi_username Normalized username.
     * @return Matching USER_ID.
     * @throws -20180 If no user with the given username exists.
     */
    FUNCTION f_get_id_by_username(
        pi_username IN t_username
    ) RETURN t_user_id;

    /**
     * Checks whether a user with the given username exists.
     *
     * @param  pi_username Normalized username.
     * @return TRUE if the username exists, FALSE otherwise.
     */
    FUNCTION f_exists_username(
        pi_username IN t_username
    ) RETURN BOOLEAN;

    /**
     * Checks whether a user with the given email address exists.
     *
     * @param  pi_email Normalized email address.
     * @return TRUE if the email exists, FALSE otherwise.
     */
    FUNCTION f_exists_email(
        pi_email IN t_email
    ) RETURN BOOLEAN;

    /**
     * Inserts a new USER_TBL row. Audit timestamps are populated by
     * DEFAULT ON NULL column defaults.
     *
     * @param  pi_username      Normalized unique username.
     * @param  pi_email         Normalized unique email address.
     * @param  pi_password_hash Self-contained PBKDF2 hash string.
     * @param  pi_is_active     Initial active flag (NULL falls back to the column default FALSE).
     * @return Generated USER_ID.
     * @throws ORA-00001 If username or email violates a unique constraint.
     */
    FUNCTION f_ins(
        pi_username      IN t_username,
        pi_email         IN t_email,
        pi_password_hash IN t_password_hash,
        pi_is_active     IN t_is_active
    ) RETURN t_user_id;

    /**
     * Updates the stored password hash and refreshes UPDATED_AT.
     * Logs a warning (no exception) if no row matches pi_user_id.
     *
     * @param  pi_user_id       Target USER_ID.
     * @param  pi_password_hash New self-contained PBKDF2 hash string.
     */
    PROCEDURE p_upd_password_hash(
        pi_user_id       IN t_user_id,
        pi_password_hash IN t_password_hash
    );

    /**
     * Updates the account active flag and refreshes UPDATED_AT.
     * Logs a warning (no exception) if no row matches pi_user_id.
     *
     * @param  pi_user_id   Target USER_ID.
     * @param  pi_is_active New active flag.
     */
    PROCEDURE p_upd_is_active(
        pi_user_id   IN t_user_id,
        pi_is_active IN t_is_active
    );

END pkg_tapi_user;
/
