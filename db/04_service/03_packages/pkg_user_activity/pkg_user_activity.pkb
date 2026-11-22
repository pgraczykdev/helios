CREATE OR REPLACE PACKAGE BODY helios_service.pkg_user_activity AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_user_activity
    -- Description: Implementation of transactional and autonomous user activity
    --              auditing for USER_ACTIVITY_TBL.
    -- Standards: Explicit CHAR semantics, anchored types, uppercase keywords,
    --            lowercase identifiers, Enterprise Logger instrumentation.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Validate activity payload
    -- ------------------------------------------------------------------------
    /**
     * Validates non-null user_id and non-blank activity_type inputs.
     *
     * @param  pi_user_id       Target user surrogate ID.
     * @param  pi_activity_type Normalized activity event type.
     * @throws -20140 If either parameter is missing or blank.
     */
    PROCEDURE p_validate_inputs(
        pi_user_id       IN t_user_id,
        pi_activity_type IN t_activity_type
    ) IS
    BEGIN
        IF pi_user_id IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_activity_err.gc_err_code_invalid_input,
                pkg_user_activity_err.gc_err_msg_invalid_input || 'pi_user_id'
            );
        END IF;

        IF TRIM(pi_activity_type) IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_activity_err.gc_err_code_invalid_input,
                pkg_user_activity_err.gc_err_msg_invalid_input || 'pi_activity_type'
            );
        END IF;
    END p_validate_inputs;

    -- ------------------------------------------------------------------------
    -- 1. PROCEDURE p_log_activity
    -- ------------------------------------------------------------------------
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
    ) IS
        lc_scope        CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_log_activity';
        l_params        logger.tab_param;
        l_activity_type t_activity_type := UPPER(TRIM(pi_activity_type));
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
        logger.append_param(p_params => l_params, p_name => 'pi_activity_type', p_val => l_activity_type);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        p_validate_inputs(
            pi_user_id       => pi_user_id,
            pi_activity_type => l_activity_type
        );

        INSERT INTO helios_service.user_activity_tbl (
            user_id,
            activity_type,
            activity_timestamp
        ) VALUES (
            pi_user_id,
            l_activity_type,
            CURRENT_TIMESTAMP
        );

        IF pi_commit THEN
            COMMIT;
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            IF pi_commit THEN
                ROLLBACK;
            END IF;
            logger.log_error(p_text => 'Failed to log user activity', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_log_activity;

    -- ------------------------------------------------------------------------
    -- 2. PROCEDURE p_log_activity_autonomous
    -- ------------------------------------------------------------------------
    /**
     * Records a user activity event inside an autonomous transaction and commits
     * immediately.
     *
     * @param  pi_user_id       Target user surrogate ID (must already be committed in USER_TBL).
     * @param  pi_activity_type Activity event type constant from pkg_user_activity_const.
     * @throws -20140 If pi_user_id is NULL or pi_activity_type is blank.
     */
    PROCEDURE p_log_activity_autonomous(
        pi_user_id       IN t_user_id,
        pi_activity_type IN t_activity_type
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
        lc_scope        CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_log_activity_autonomous';
        l_params        logger.tab_param;
        l_activity_type t_activity_type := UPPER(TRIM(pi_activity_type));
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_user_id', p_val => pi_user_id);
        logger.append_param(p_params => l_params, p_name => 'pi_activity_type', p_val => l_activity_type);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        p_validate_inputs(
            pi_user_id       => pi_user_id,
            pi_activity_type => l_activity_type
        );

        INSERT INTO helios_service.user_activity_tbl (
            user_id,
            activity_type,
            activity_timestamp
        ) VALUES (
            pi_user_id,
            l_activity_type,
            CURRENT_TIMESTAMP
        );

        COMMIT;
        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            logger.log_error(p_text => 'Failed to log autonomous user activity', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_log_activity_autonomous;

    -- ------------------------------------------------------------------------
    -- 3. PROCEDURE p_log_activity_by_username
    -- ------------------------------------------------------------------------
    /**
     * Resolves a user by username and records an activity event (transactionally
     * or autonomously).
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
    ) IS
        lc_scope   CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'p_log_activity_by_username';
        l_params   logger.tab_param;
        l_username t_username := LOWER(TRIM(pi_username));
        l_user_id  t_user_id;
    BEGIN
        logger.append_param(p_params => l_params, p_name => 'pi_username', p_val => l_username);
        logger.append_param(p_params => l_params, p_name => 'pi_activity_type', p_val => pi_activity_type);
        logger.append_param(p_params => l_params, p_name => 'pi_autonomous', p_val => pi_autonomous);
        logger.append_param(p_params => l_params, p_name => 'pi_commit', p_val => pi_commit);
        logger.log(p_text => 'START', p_scope => lc_scope, p_params => l_params);

        IF l_username IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_user_activity_err.gc_err_code_invalid_input,
                pkg_user_activity_err.gc_err_msg_invalid_input || 'pi_username'
            );
        END IF;

        BEGIN
            SELECT user_id
              INTO l_user_id
              FROM helios_service.user_tbl
             WHERE username = l_username;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(
                    pkg_user_activity_err.gc_err_code_user_not_found,
                    pkg_user_activity_err.gc_err_msg_user_not_found || l_username
                );
        END;

        IF pi_autonomous THEN
            p_log_activity_autonomous(
                pi_user_id       => l_user_id,
                pi_activity_type => pi_activity_type
            );
        ELSE
            p_log_activity(
                pi_user_id       => l_user_id,
                pi_activity_type => pi_activity_type,
                pi_commit        => pi_commit
            );
        END IF;

        logger.log(p_text => 'END', p_scope => lc_scope);
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to log activity by username', p_scope => lc_scope, p_params => l_params);
            RAISE;
    END p_log_activity_by_username;

END pkg_user_activity;
/
