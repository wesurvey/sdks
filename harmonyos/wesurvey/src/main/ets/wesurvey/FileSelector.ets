import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { UIContext } from '@ohos.arkui.UIContext';
import { camera, cameraPicker } from '@kit.CameraKit';
import { picker } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

const MENU_ITEM_COLOR = '#181818';
const PHOTO_PICKER_MAX_SELECT = 50;
const DOCUMENT_PICKER_MAX_SELECT = 500;
const MAX_SUFFIX_FILTER_LENGTH = 100;
const CAMERA_UNAVAILABLE_MESSAGE = '当前设备无法使用相机';

const IMAGE_EXTENSIONS: string[] = [
  '.jpg',
  '.jpeg',
  '.png',
  '.gif',
  '.webp',
  '.bmp',
  '.heic',
  '.heif',
  '.avif',
  '.svg',
];

const VIDEO_EXTENSIONS: string[] = [
  '.mp4',
  '.mov',
  '.m4v',
  '.avi',
  '.mkv',
  '.webm',
  '.3gp',
  '.flv',
  '.wmv',
];

enum PickerAction {
  PhotoLibrary,
  TakePhoto,
  RecordVideo,
  Document,
}

export interface FileSelectorAcceptSummary {
  allowsImage: boolean;
  allowsVideo: boolean;
  allowsOtherFiles: boolean;
  suffixFilters: string[];
}

function isExplicitExtension(token: string): boolean {
  return token.startsWith('.') && token.length > 1 && !token.includes('*') && !token.includes('/') && !token.includes(' ');
}

function buildSuffixFilters(entries: string[]): string[] {
  if (entries.length === 0) {
    return [];
  }
  const filters: string[] = [];
  let totalLength = 0;
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i];
    if (!isExplicitExtension(entry)) {
      return [];
    }
    totalLength += entry.length + (filters.length > 0 ? 1 : 0);
    if (totalLength > MAX_SUFFIX_FILTER_LENGTH) {
      return [];
    }
    if (!filters.includes(entry)) {
      filters.push(entry);
    }
  }
  return filters;
}

/**
 * 解析 `<input type="file" accept="...">` 传给 ArkWeb 的类型列表，
 * 用于决定菜单项、相册 MIME 过滤以及文档选择器的后缀过滤。
 */
export function classifyAcceptTypes(acceptTypes: string[]): FileSelectorAcceptSummary {
  const normalized: string[] = [];
  for (let i = 0; i < acceptTypes.length; i++) {
    const parts = acceptTypes[i].split(',');
    for (let j = 0; j < parts.length; j++) {
      const item = parts[j].trim().toLowerCase();
      if (item.length > 0) {
        normalized.push(item);
      }
    }
  }

  if (normalized.length === 0 || normalized.includes('*/*') || normalized.includes('.*')) {
    return {
      allowsImage: true,
      allowsVideo: true,
      allowsOtherFiles: true,
      suffixFilters: [],
    };
  }

  let allowsImage = false;
  let allowsVideo = false;
  let allowsOtherFiles = false;

  for (let i = 0; i < normalized.length; i++) {
    const entry = normalized[i];
    if (entry.startsWith('image/') || IMAGE_EXTENSIONS.includes(entry)) {
      allowsImage = true;
    } else if (entry.startsWith('video/') || VIDEO_EXTENSIONS.includes(entry)) {
      allowsVideo = true;
    } else {
      allowsOtherFiles = true;
    }
  }

  return {
    allowsImage,
    allowsVideo,
    allowsOtherFiles,
    suffixFilters: buildSuffixFilters(normalized),
  };
}

function buildMenuActions(summary: FileSelectorAcceptSummary): PickerAction[] {
  const actions: PickerAction[] = [];
  if (summary.allowsImage || summary.allowsVideo) {
    actions.push(PickerAction.PhotoLibrary);
  }
  if (summary.allowsImage) {
    actions.push(PickerAction.TakePhoto);
  }
  if (summary.allowsVideo) {
    actions.push(PickerAction.RecordVideo);
  }
  if (summary.allowsOtherFiles) {
    actions.push(PickerAction.Document);
  }
  return actions;
}

function buttonForAction(action: PickerAction): promptAction.Button {
  switch (action) {
    case PickerAction.PhotoLibrary:
      return { text: '图库', color: MENU_ITEM_COLOR };
    case PickerAction.TakePhoto:
      return { text: '拍照', color: MENU_ITEM_COLOR };
    case PickerAction.RecordVideo:
      return { text: '录像', color: MENU_ITEM_COLOR };
    case PickerAction.Document:
      return { text: '文件管理', color: MENU_ITEM_COLOR };
  }
}

function toMenuButtons(
  actions: PickerAction[],
): [
  promptAction.Button,
  promptAction.Button?,
  promptAction.Button?,
  promptAction.Button?,
  promptAction.Button?,
  promptAction.Button?,
] {
  const b0 = buttonForAction(actions[0]);
  if (actions.length === 1) {
    return [b0];
  }
  const b1 = buttonForAction(actions[1]);
  if (actions.length === 2) {
    return [b0, b1];
  }
  const b2 = buttonForAction(actions[2]);
  if (actions.length === 3) {
    return [b0, b1, b2];
  }
  const b3 = buttonForAction(actions[3]);
  return [b0, b1, b2, b3];
}

function photoMimeType(summary: FileSelectorAcceptSummary): photoAccessHelper.PhotoViewMIMETypes {
  if (summary.allowsImage && summary.allowsVideo) {
    return photoAccessHelper.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE;
  }
  if (summary.allowsImage) {
    return photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
  }
  return photoAccessHelper.PhotoViewMIMETypes.VIDEO_TYPE;
}

function showCameraUnavailableToast(uiContext: UIContext): void {
  try {
    uiContext.getPromptAction().showToast({ message: CAMERA_UNAVAILABLE_MESSAGE });
  } catch (_error) {
  }
}

function launchPhotoPicker(
  summary: FileSelectorAcceptSummary,
  isMultiple: boolean,
  resolve: (uris: string[]) => void,
): void {
  try {
    const options = new photoAccessHelper.PhotoSelectOptions();
    options.MIMEType = photoMimeType(summary);
    options.maxSelectNumber = isMultiple ? PHOTO_PICKER_MAX_SELECT : 1;
    // 菜单已单独提供拍照/录像入口，避免无相机设备上相册内出现不可用拍摄入口。
    options.isPhotoTakingSupported = false;
    const photoPicker = new photoAccessHelper.PhotoViewPicker();
    photoPicker.select(options).then((result: photoAccessHelper.PhotoSelectResult) => {
      resolve(result.photoUris ?? []);
    }).catch(() => {
      resolve([]);
    });
  } catch (_error) {
    resolve([]);
  }
}

function launchDocumentPicker(
  context: common.UIAbilityContext,
  summary: FileSelectorAcceptSummary,
  isMultiple: boolean,
  resolve: (uris: string[]) => void,
): void {
  try {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = isMultiple ? DOCUMENT_PICKER_MAX_SELECT : 1;
    if (summary.suffixFilters.length > 0) {
      options.fileSuffixFilters = summary.suffixFilters;
    }
    const documentPicker = new picker.DocumentViewPicker(context);
    documentPicker.select(options).then((uris: string[]) => {
      resolve(uris ?? []);
    }).catch(() => {
      resolve([]);
    });
  } catch (_error) {
    resolve([]);
  }
}

function launchCamera(
  uiContext: UIContext,
  context: common.UIAbilityContext,
  mediaTypes: cameraPicker.PickerMediaType[],
  resolve: (uris: string[]) => void,
): void {
  try {
    const profile: cameraPicker.PickerProfile = {
      cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK,
    };
    cameraPicker.pick(context, mediaTypes, profile).then((result: cameraPicker.PickerResult) => {
      if (result.resultCode === 0 && result.resultUri && result.resultUri.length > 0) {
        resolve([result.resultUri]);
      } else {
        resolve([]);
      }
    }).catch(() => {
      showCameraUnavailableToast(uiContext);
      resolve([]);
    });
  } catch (_error) {
    showCameraUnavailableToast(uiContext);
    resolve([]);
  }
}

function executeAction(
  action: PickerAction,
  uiContext: UIContext,
  context: common.UIAbilityContext,
  summary: FileSelectorAcceptSummary,
  isMultiple: boolean,
  resolve: (uris: string[]) => void,
): void {
  switch (action) {
    case PickerAction.PhotoLibrary:
      launchPhotoPicker(summary, isMultiple, resolve);
      break;
    case PickerAction.TakePhoto:
      launchCamera(uiContext, context, [cameraPicker.PickerMediaType.PHOTO], resolve);
      break;
    case PickerAction.RecordVideo:
      launchCamera(uiContext, context, [cameraPicker.PickerMediaType.VIDEO], resolve);
      break;
    case PickerAction.Document:
      launchDocumentPicker(context, summary, isMultiple, resolve);
      break;
  }
}

/**
 * 接管 ArkWeb 的文件选择请求，确保在取消、无相机或任意异常时都回传结果，
 * 避免 Chromium 文件选择器因未结束回调而锁死后续点击。
 */
export function handleShowFileSelector(uiContext: UIContext, event: OnShowFileSelectorEvent): boolean {
  const mode = event.fileSelector.getMode();
  if (mode !== FileSelectorMode.FileOpenMode && mode !== FileSelectorMode.FileOpenMultipleMode) {
    return false;
  }

  let resolved = false;
  const resolve = (uris: string[]): void => {
    if (resolved) {
      return;
    }
    resolved = true;
    try {
      event.result.handleFileList(uris);
    } catch (_error) {
    }
  };

  const context = uiContext.getHostContext() as common.UIAbilityContext | undefined;
  if (!context) {
    resolve([]);
    return true;
  }

  const isMultiple = mode === FileSelectorMode.FileOpenMultipleMode;
  const summary = classifyAcceptTypes(event.fileSelector.getAcceptType());

  if (event.fileSelector.isCapture() && (summary.allowsImage || summary.allowsVideo)) {
    const mediaTypes: cameraPicker.PickerMediaType[] = [];
    if (summary.allowsImage) {
      mediaTypes.push(cameraPicker.PickerMediaType.PHOTO);
    }
    if (summary.allowsVideo) {
      mediaTypes.push(cameraPicker.PickerMediaType.VIDEO);
    }
    launchCamera(uiContext, context, mediaTypes, resolve);
    return true;
  }

  const actions = buildMenuActions(summary);
  if (actions.length === 0) {
    resolve([]);
    return true;
  }

  if (actions.length === 1) {
    executeAction(actions[0], uiContext, context, summary, isMultiple, resolve);
    return true;
  }

  try {
    uiContext.getPromptAction().showActionMenu({
      buttons: toMenuButtons(actions),
    }).then((response: promptAction.ActionMenuSuccessResponse) => {
      const selected = actions[response.index];
      if (selected === undefined) {
        resolve([]);
        return;
      }
      executeAction(selected, uiContext, context, summary, isMultiple, resolve);
    }).catch(() => {
      resolve([]);
    });
  } catch (_error) {
    resolve([]);
  }

  return true;
}
