export class WeSurveyException extends Error {
  code: string;

  constructor(code: string, message: string) {
    super(message);
    this.code = code;
  }

  static invalidUrl(): WeSurveyException {
    return new WeSurveyException('invalid_url', 'Survey URL is invalid.');
  }

  static unsupportedScheme(): WeSurveyException {
    return new WeSurveyException('unsupported_scheme', 'Only https URLs are allowed.');
  }

  static hostNotAllowed(): WeSurveyException {
    return new WeSurveyException('host_not_allowed', 'Navigation host is not allowlisted.');
  }

  static alreadyPresented(): WeSurveyException {
    return new WeSurveyException('already_presented', 'A WeSurvey session is already presented.');
  }

  static missingPresenter(): WeSurveyException {
    return new WeSurveyException('missing_presenter', 'UIContext is required.');
  }

  static loadFailed(detail: string): WeSurveyException {
    return new WeSurveyException('load_failed', detail);
  }
}
