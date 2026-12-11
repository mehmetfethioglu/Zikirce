import {
  handleCreateGroup,
  handleGetMyGroups,
  handleJoinGroup,
  handleLeaveGroup,
} from './handlers/groups';
import {
  handleGetEntitlement,
  handleVerifyEntitlement,
} from './handlers/entitlements';
import {
  handleDeleteAccount,
  handleGenerateRecoveryCode,
  handleGetAuthStatus,
  handleOAuthLinkOrRestore,
  handleRestoreWithRecoveryCode,
  handleUnlinkProvider,
} from './handlers/auth';
import {
  handleAudioClip,
  handleCorpusFile,
  handleManifest,
} from './handlers/content';
import {
  handleAppleAppSiteAssociation,
  handleAssetLinks,
  handleChallengeLanding,
  handleDuelLanding,
} from './handlers/challenge_link';
import { handleDuelRoute } from './handlers/duel';
import {
  handleGetDailyLeaderboard,
  handleSubmitDailyScore,
} from './handlers/leaderboard';
import { handleGetWeeklyLeague } from './handlers/league';
import { handleClaimNickname } from './handlers/nickname';
import {
  handleRegisterPushToken,
  handleUpdatePushPreferences,
} from './handlers/push';
import { handleGetSync, handlePutSync } from './handlers/sync';
import { handleTelemetryBatch } from './handlers/telemetry';
import { CORS_HEADERS, errorResponse, jsonResponse, logError } from './utils';

export { DuelRoomObject } from './duel_room';

export default {
  async fetch(
    request: Request,
    env: Env,
    ctx: ExecutionContext,
  ): Promise<Response> {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    try {
      if (request.method === 'GET' && path === '/v1/health') {
        return jsonResponse({
          ok: true,
          service: 'cuhela-api',
          env: env.APP_ENV ?? 'production',
          timestamp: new Date().toISOString(),
        });
      }

      if (request.method === 'GET' && path === '/v1/content/manifest') {
        return await handleManifest(request, env, ctx);
      }

      if (request.method === 'GET' && path.startsWith('/v1/content/corpus/')) {
        const fileName = path.slice('/v1/content/corpus/'.length);
        return await handleCorpusFile(request, env, ctx, fileName);
      }

      if (request.method === 'GET' && path.startsWith('/v1/content/audio/')) {
        const rest = path.slice('/v1/content/audio/'.length);
        const slashIdx = rest.indexOf('/');
        if (slashIdx > 0) {
          const kind = rest.slice(0, slashIdx);
          const fileName = rest.slice(slashIdx + 1);
          return await handleAudioClip(request, env, ctx, kind, fileName);
        }
        return errorResponse('INVALID_FILE', 'Invalid audio clip path', 400);
      }

      if (path === '/v1/sync' && request.method === 'PUT') {
        return await handlePutSync(request, env);
      }

      if (path === '/v1/sync' && request.method === 'GET') {
        return await handleGetSync(request, env);
      }

      if (path === '/v1/auth/status' && request.method === 'GET') {
        return await handleGetAuthStatus(request, env);
      }

      if (path === '/v1/auth/oauth' && request.method === 'POST') {
        return await handleOAuthLinkOrRestore(request, env);
      }

      if (path === '/v1/auth/unlink' && request.method === 'POST') {
        return await handleUnlinkProvider(request, env);
      }

      if (path === '/v1/auth/recovery-code' && request.method === 'POST') {
        return await handleGenerateRecoveryCode(request, env);
      }

      if (path === '/v1/auth/restore-code' && request.method === 'POST') {
        return await handleRestoreWithRecoveryCode(request, env);
      }

      if (path === '/v1/account' && request.method === 'DELETE') {
        return await handleDeleteAccount(request, env);
      }

      if (path === '/v1/entitlement' && request.method === 'GET') {
        return await handleGetEntitlement(request, env);
      }

      if (path === '/v1/entitlement/verify' && request.method === 'POST') {
        return await handleVerifyEntitlement(request, env);
      }

      if (path === '/v1/profile/nickname' && request.method === 'POST') {
        return await handleClaimNickname(request, env);
      }

      if (path === '/v1/daily/score' && request.method === 'POST') {
        return await handleSubmitDailyScore(request, env, ctx);
      }

      if (path === '/v1/daily/leaderboard' && request.method === 'GET') {
        return await handleGetDailyLeaderboard(request, env, ctx);
      }

      if (path === '/v1/league/weekly' && request.method === 'GET') {
        return await handleGetWeeklyLeague(request, env);
      }

      if (path === '/v1/push/register' && request.method === 'POST') {
        return await handleRegisterPushToken(request, env);
      }

      if (path === '/v1/push/preferences' && request.method === 'PUT') {
        return await handleUpdatePushPreferences(request, env);
      }

      if (path === '/v1/groups/create' && request.method === 'POST') {
        return await handleCreateGroup(request, env);
      }

      if (path === '/v1/groups/join' && request.method === 'POST') {
        return await handleJoinGroup(request, env);
      }

      if (path === '/v1/groups/leave' && request.method === 'POST') {
        return await handleLeaveGroup(request, env);
      }

      if (path === '/v1/groups/mine' && request.method === 'GET') {
        return await handleGetMyGroups(request, env);
      }

      if (path.startsWith('/v1/duel')) {
        const duelResp = await handleDuelRoute(request, env, path);
        if (duelResp) return duelResp;
      }

      if (path.startsWith('/d/') && request.method === 'GET') {
        return handleDuelLanding(path.slice(3), env);
      }

      if (path.startsWith('/c/') && request.method === 'GET') {
        return handleChallengeLanding(path.slice(3), env);
      }

      if (path === '/.well-known/apple-app-site-association' && request.method === 'GET') {
        return handleAppleAppSiteAssociation();
      }

      if (path === '/.well-known/assetlinks.json' && request.method === 'GET') {
        return handleAssetLinks();
      }

      if (path === '/v1/telemetry/batch' && request.method === 'POST') {
        return await handleTelemetryBatch(request, env);
      }

      return errorResponse('NOT_FOUND', 'Route not found', 404);
    } catch (error) {
      logError('unhandled_worker_error', error, {
        method: request.method,
        path,
      });
      const msg = error instanceof Error ? error.message : String(error);
      if (/exceeded.*limit|daily row read|code[:\s]+7500/i.test(msg)) {
        return jsonResponse(
          {
            error: {
              code: 'QUOTA_EXCEEDED',
              message: 'Cloud database daily read limit reached; please try again shortly.',
            },
          },
          503,
          { 'Retry-After': '300' },
        );
      }
      return errorResponse('INTERNAL_ERROR', 'Internal server error', 500);
    }
  },
} satisfies ExportedHandler<Env>;
