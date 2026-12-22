import { abilityAccessCtrl, bundleManager, common, Permissions } from '@kit.AbilityKit';
import { UIContext } from '@ohos.arkui.UIContext';
import { isAllowedPermissionOrigin } from './Configuration';

const PERM_APPROXIMATELY_LOCATION: Permissions = 'ohos.permission.APPROXIMATELY_LOCATION';
const PERM_LOCATION: Permissions = 'ohos.permission.LOCATION';
const PERM_CAMERA: Permissions = 'ohos.permission.CAMERA';
const PERM_MICROPHONE: Permissions = 'ohos.permission.MICROPHONE';

interface SelfPermissionState {
  accessTokenId: number;
  declaredPermissions: string[];
}

function readSelfPermissionState(): SelfPermissionState | undefined {
  try {
    const flags =
      bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION |
      bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_REQUESTED_PERMISSION;
    const info = bundleManager.getBundleInfoForSelfSync(flags);
    const declaredPermissions: string[] = [];
    const details = info.reqPermissionDetails ?? [];
    for (let i = 0; i < details.length; i++) {
      declaredPermissions.push(details[i].name);
    }
    return {
      accessTokenId: info.appInfo.accessTokenId,
      declaredPermissions,
    };
  } catch (_error) {
    return undefined;
  }
}

function isPermissionGranted(
  atManager: abilityAccessCtrl.AtManager,
  accessTokenId: number,
  permission: Permissions,
): boolean {
  try {
    return (
      atManager.checkAccessTokenSync(accessTokenId, permission) ===
      abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED
    );
  } catch (_error) {
    return false;
  }
}

/**
 * HarmonyOS 要求申请精确位置时必须同时声明并申请模糊位置；
 * 若宿主仅声明了 LOCATION 而未声明 APPROXIMATELY_LOCATION，直接申请会失败，因此此处过滤掉。
 */
function collectDeclaredLocationPermissions(declaredPermissions: string[]): Permissions[] {
  if (!declaredPermissions.includes(PERM_APPROXIMATELY_LOCATION)) {
    return [];
  }
  const result: Permissions[] = [PERM_APPROXIMATELY_LOCATION];
  if (declaredPermissions.includes(PERM_LOCATION)) {
    result.push(PERM_LOCATION);
  }
  return result;
}

function permissionForResource(resource: string): Permissions | undefined {
  if (resource === ProtectedResourceType.VIDEO_CAPTURE) {
    return PERM_CAMERA;
  }
  if (resource === ProtectedResourceType.AUDIO_CAPTURE) {
    return PERM_MICROPHONE;
  }
  return undefined;
}

function grantOrDenyResources(
  request: PermissionRequest,
  resources: string[],
  atManager: abilityAccessCtrl.AtManager,
  accessTokenId: number,
): void {
  const granted: string[] = [];
  for (let i = 0; i < resources.length; i++) {
    const resource = resources[i];
    const permission = permissionForResource(resource);
    if (permission && isPermissionGranted(atManager, accessTokenId, permission)) {
      granted.push(resource);
    }
  }
  try {
    if (granted.length > 0) {
      request.grant(granted);
    } else {
      request.deny();
    }
  } catch (_error) {
  }
}

/**
 * 处理 ArkWeb 的定位授权回调：
 * - 仅允许 HTTPS 且域名在白名单内的来源；
 * - 仅在宿主 module.json5 已声明对应权限时才弹窗申请，避免 SDK 强行注入敏感权限。
 */
export function handleGeolocationShow(
  uiContext: UIContext,
  event: OnGeolocationShowEvent,
  allowedHosts: string[],
): void {
  const origin = event.origin;
  let resolved = false;
  const resolve = (allow: boolean): void => {
    if (resolved) {
      return;
    }
    resolved = true;
    try {
      event.geolocation.invoke(origin, allow, false);
    } catch (_error) {
    }
  };

  if (!isAllowedPermissionOrigin(origin, allowedHosts)) {
    resolve(false);
    return;
  }

  const state = readSelfPermissionState();
  if (!state) {
    resolve(false);
    return;
  }

  const declared = collectDeclaredLocationPermissions(state.declaredPermissions);
  if (declared.length === 0) {
    resolve(false);
    return;
  }

  const atManager = abilityAccessCtrl.createAtManager();
  for (let i = 0; i < declared.length; i++) {
    if (isPermissionGranted(atManager, state.accessTokenId, declared[i])) {
      resolve(true);
      return;
    }
  }

  const context = uiContext.getHostContext() as common.UIAbilityContext | undefined;
  if (!context) {
    resolve(false);
    return;
  }

  try {
    atManager.requestPermissionsFromUser(context, declared).then((result) => {
      const results = result.authResults ?? [];
      let allowed = false;
      for (let i = 0; i < results.length; i++) {
        if (results[i] === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
          allowed = true;
          break;
        }
      }
      resolve(allowed);
    }).catch(() => {
      resolve(false);
    });
  } catch (_error) {
    resolve(false);
  }
}

/**
 * 处理 ArkWeb 的音视频采集权限回调（CAMERA / MICROPHONE）：
 * - 仅允许 HTTPS 且域名在白名单内的来源；
 * - 仅对宿主 module.json5 已声明的权限发起运行时申请，并按实际授权结果逐项 grant。
 */
export function handlePermissionRequest(
  uiContext: UIContext,
  event: OnPermissionRequestEvent,
  allowedHosts: string[],
): void {
  const request = event.request;
  let resolved = false;
  const deny = (): void => {
    if (resolved) {
      return;
    }
    resolved = true;
    try {
      request.deny();
    } catch (_error) {
    }
  };

  let origin = '';
  try {
    origin = request.getOrigin();
  } catch (_error) {
    deny();
    return;
  }

  if (!isAllowedPermissionOrigin(origin, allowedHosts)) {
    deny();
    return;
  }

  let resources: string[] = [];
  try {
    resources = request.getAccessibleResource() ?? [];
  } catch (_error) {
    deny();
    return;
  }

  const neededPermissions: Permissions[] = [];
  for (let i = 0; i < resources.length; i++) {
    const permission = permissionForResource(resources[i]);
    if (permission && !neededPermissions.includes(permission)) {
      neededPermissions.push(permission);
    }
  }
  if (neededPermissions.length === 0) {
    deny();
    return;
  }

  const state = readSelfPermissionState();
  if (!state) {
    deny();
    return;
  }

  const atManager = abilityAccessCtrl.createAtManager();
  const missingDeclared: Permissions[] = [];
  for (let i = 0; i < neededPermissions.length; i++) {
    const permission = neededPermissions[i];
    if (
      !isPermissionGranted(atManager, state.accessTokenId, permission) &&
      state.declaredPermissions.includes(permission)
    ) {
      missingDeclared.push(permission);
    }
  }

  const finishWithCurrentState = (): void => {
    if (resolved) {
      return;
    }
    resolved = true;
    grantOrDenyResources(request, resources, atManager, state.accessTokenId);
  };

  if (missingDeclared.length === 0) {
    finishWithCurrentState();
    return;
  }

  const context = uiContext.getHostContext() as common.UIAbilityContext | undefined;
  if (!context) {
    finishWithCurrentState();
    return;
  }

  try {
    atManager.requestPermissionsFromUser(context, missingDeclared).then(() => {
      finishWithCurrentState();
    }).catch(() => {
      finishWithCurrentState();
    });
  } catch (_error) {
    finishWithCurrentState();
  }
}
