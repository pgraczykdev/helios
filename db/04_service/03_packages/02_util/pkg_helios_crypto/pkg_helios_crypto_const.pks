CREATE OR REPLACE PACKAGE helios_service.pkg_helios_crypto_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_helios_crypto_const (Specification Only)
    -- Description: Central Single Source of Truth (SSOT) for cryptographic
    --              algorithm identifiers, digest sizes, PBKDF2 defaults,
    --              and encoding constants.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. SUPPORTED PBKDF2 ALGORITHM IDENTIFIERS
    -- ------------------------------------------------------------------------
    gc_algo_pbkdf2_sha512        CONSTANT VARCHAR2(30 CHAR) := 'pbkdf2_hmac_sha512';
    gc_algo_pbkdf2_sha256        CONSTANT VARCHAR2(30 CHAR) := 'pbkdf2_hmac_sha256';

    -- ------------------------------------------------------------------------
    -- 2. UNDERLYING HMAC DIGEST BYTE LENGTHS
    -- ------------------------------------------------------------------------
    gc_hmac_sha512_bytes         CONSTANT PLS_INTEGER := 64;
    gc_hmac_sha256_bytes         CONSTANT PLS_INTEGER := 32;

    -- ------------------------------------------------------------------------
    -- 3. DEFAULT PBKDF2 PARAMETERS (RFC 2898 via DBMS_CRYPTO.MAC)
    -- ------------------------------------------------------------------------
    gc_default_pbkdf2_iterations CONSTANT PLS_INTEGER := 15000;
    gc_default_salt_bytes        CONSTANT PLS_INTEGER := 16;
    gc_default_keylen_bytes      CONSTANT PLS_INTEGER := 32;

    -- ------------------------------------------------------------------------
    -- 4. ENCODING & BINARY CONSTANTS
    -- ------------------------------------------------------------------------
    gc_default_charset           CONSTANT VARCHAR2(20 CHAR) := 'AL32UTF8';
    gc_zero_byte_hex             CONSTANT VARCHAR2(2 CHAR)  := '00';

END pkg_helios_crypto_const;
/
