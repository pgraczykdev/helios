CREATE OR REPLACE PACKAGE helios_service.pkg_user_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_const (Specification Only)
    -- Description: Central repository for user domain policy constants:
    --              stored password hash format delimiter, password strength
    --              policy, and email validation regex.
    --              Cryptographic algorithm constants live in pkg_helios_crypto_const.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. PASSWORD FORMAT & POLICY CONSTANTS
    --    Stored format: <algorithm>$<iterations>$<salt_hex>$<hash_hex>
    -- ------------------------------------------------------------------------
    gc_hash_delimiter      CONSTANT VARCHAR2(1 CHAR) := '$';
    gc_min_password_length CONSTANT PLS_INTEGER      := 8;

    -- ------------------------------------------------------------------------
    -- 2. INPUT VALIDATION PATTERNS
    -- ------------------------------------------------------------------------
    gc_email_regex         CONSTANT VARCHAR2(100 CHAR) := '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$';

END pkg_user_const;
/
