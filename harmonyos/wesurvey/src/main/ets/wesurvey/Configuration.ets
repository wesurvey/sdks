import { WeSurveyException } from './Error';

export enum WeSurveyPresentationMode {
  HalfSheet = 'halfSheet',
  FullScreen = 'fullScreen'
}

export class WeSurveyConfiguration {
  presentationMode: WeSurveyPresentationMode = WeSurveyPresentationMode.HalfSheet;
  portraitHeightFraction: number = 0.8;
  landscapeWidthFraction: number = 0.5;
  dismissOnSubmit: boolean = true;
  dismissOnBackdrop: boolean = true;
  extraAllowedHosts: string[] = [];

  clampedPortrait(): number {
    return Math.min(0.8, Math.max(0.4, this.portraitHeightFraction));
  }

  clampedLandscape(): number {
    return Math.min(0.8, Math.max(0.5, this.landscapeWidthFraction));
  }
}

const QUERY_NAME = 'wesurvey_sdk';
const QUERY_VALUE = '1';

function extractScheme(url: string): string | undefined {
  const colon = url.indexOf(':');
  if (colon <= 0) {
    return undefined;
  }
  const scheme = url.substring(0, colon).toLowerCase();
  if (!/^[a-z][a-z0-9+.-]*$/.test(scheme)) {
    return undefined;
  }
  return scheme;
}

export function appendSdkQuery(url: string): string {
  assertHttps(url);
  const hashIndex = url.indexOf('#');
  const withoutHash = hashIndex >= 0 ? url.substring(0, hashIndex) : url;
  const fragment = hashIndex >= 0 ? url.substring(hashIndex) : '';
  const queryIndex = withoutHash.indexOf('?');
  const base = queryIndex >= 0 ? withoutHash.substring(0, queryIndex) : withoutHash;
  const rawQuery = queryIndex >= 0 ? withoutHash.substring(queryIndex + 1) : '';
  const pairs = rawQuery.length === 0 ? [] : rawQuery.split('&').filter((pair) => {
    if (!pair) {
      return false;
    }
    const eqIndex = pair.indexOf('=');
    const key = eqIndex >= 0 ? pair.substring(0, eqIndex) : pair;
    return key !== QUERY_NAME;
  });
  pairs.push(`${QUERY_NAME}=${QUERY_VALUE}`);
  return `${base}?${pairs.join('&')}${fragment}`;
}

export function assertHttps(url: string): void {
  if (!url) {
    throw WeSurveyException.invalidUrl();
  }
  const scheme = extractScheme(url);
  if (!scheme) {
    throw WeSurveyException.invalidUrl();
  }
  if (scheme !== 'https') {
    throw WeSurveyException.unsupportedScheme();
  }
  if (!parseUrlHost(url)) {
    throw WeSurveyException.invalidUrl();
  }
}

export function parseUrlHost(url: string): string {
  const scheme = extractScheme(url);
  if (!scheme || url.substring(scheme.length, scheme.length + 3) !== '://') {
    return '';
  }
  const rest = url.substring(scheme.length + 3);
  // Chromium/ArkWeb 会把特殊协议中的反斜杠归一化为正斜杠，必须一并作为 authority 边界截断。
  const authorityEnd = rest.search(/[/?#\\]/);
  const hostPort = authorityEnd >= 0 ? rest.substring(0, authorityEnd) : rest;
  const at = hostPort.lastIndexOf('@');
  const hostOnly = at >= 0 ? hostPort.substring(at + 1) : hostPort;
  if (hostOnly.startsWith('[')) {
    const closeBracket = hostOnly.indexOf(']');
    if (closeBracket < 0) {
      return '';
    }
    const suffix = hostOnly.substring(closeBracket + 1);
    if (suffix.length > 0 && !suffix.startsWith(':')) {
      return '';
    }
    return hostOnly.substring(0, closeBracket + 1).toLowerCase();
  }
  const colon = hostOnly.indexOf(':');
  return (colon >= 0 ? hostOnly.substring(0, colon) : hostOnly).toLowerCase();
}

export function collectAllowedHosts(surveyUrl: string, extra: string[]): string[] {
  const hosts: string[] = [];
  const host = parseUrlHost(surveyUrl);
  if (host) {
    hosts.push(host);
  }
  for (const item of extra) {
    const normalized = item.trim().toLowerCase();
    if (normalized.length > 0 && hosts.indexOf(normalized) < 0) {
      hosts.push(normalized);
    }
  }
  return hosts;
}

export function navigationError(url: string, allowedHosts: string[]): WeSurveyException | undefined {
  if (!url) {
    return WeSurveyException.invalidUrl();
  }
  const scheme = extractScheme(url);
  if (!scheme) {
    return WeSurveyException.invalidUrl();
  }
  if (scheme === 'about' || scheme === 'blob') {
    return undefined;
  }
  if (scheme !== 'https') {
    return WeSurveyException.unsupportedScheme();
  }
  const host = parseUrlHost(url);
  if (!host || allowedHosts.indexOf(host) < 0) {
    return WeSurveyException.hostNotAllowed();
  }
  return undefined;
}

/**
 * 校验定位与音视频权限请求的来源，严格要求 HTTPS 且域名在白名单内，
 * 不放行 `about:` / `blob:` 等无独立权威域的协议。
 */
export function isAllowedPermissionOrigin(origin: string, allowedHosts: string[]): boolean {
  if (!origin) {
    return false;
  }
  if (extractScheme(origin) !== 'https') {
    return false;
  }
  const host = parseUrlHost(origin);
  return !!host && allowedHosts.indexOf(host) >= 0;
}
