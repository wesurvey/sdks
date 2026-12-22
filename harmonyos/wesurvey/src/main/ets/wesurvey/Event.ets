export interface WeSurveyEventPayload {
  answer_hash?: string;
  auto_close?: boolean;
  reason?: string;
  code?: string;
  message?: string;
}

export interface WeSurveyEvent {
  source: string;
  version: number;
  type: string;
  payload?: WeSurveyEventPayload;
}

export function getAnswerHash(event: WeSurveyEvent): string | undefined {
  return event.payload?.answer_hash;
}

export function getAutoClose(event: WeSurveyEvent): boolean {
  return event.payload?.auto_close !== false;
}

export function getDismissReason(event: WeSurveyEvent): string | undefined {
  return event.payload?.reason;
}

export function getErrorCode(event: WeSurveyEvent): string | undefined {
  return event.payload?.code;
}

export function parseWeSurveyEvent(raw: string | Object): WeSurveyEvent | undefined {
  let parsed: Record<string, Object> = {};
  if (typeof raw === 'string') {
    try {
      parsed = JSON.parse(raw) as Record<string, Object>;
    } catch (_e) {
      return undefined;
    }
  } else {
    parsed = raw as Record<string, Object>;
  }
  if (parsed['source'] !== 'wesurvey' || parsed['version'] !== 1) {
    return undefined;
  }
  const type = parsed['type'];
  if (typeof type !== 'string') {
    return undefined;
  }
  return {
    source: 'wesurvey',
    version: 1,
    type: type,
    payload: parsed['payload'] as WeSurveyEventPayload,
  };
}
