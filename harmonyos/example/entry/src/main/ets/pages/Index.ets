import {
  WeSurvey,
  WeSurveyConfiguration,
  WeSurveyPresentationMode,
  WeSurveySession,
} from '@wesurvey/app-sdk';

@Entry
@Component
struct WeSurveyExample {
  @State url: string = '';
  @State log: string = '';
  @State fullScreen: boolean = false;
  session?: WeSurveySession;

  build() {
    Column({ space: 12 }) {
      TextInput({ text: this.url, placeholder: 'https://…/s2/{sid}/{hash}/' })
        .onChange((value: string) => {
          this.url = value;
        })
      Toggle({ type: ToggleType.Switch, isOn: this.fullScreen })
        .onChange((on: boolean) => {
          this.fullScreen = on;
        })
      Button('Present')
        .onClick(() => {
          const configuration = new WeSurveyConfiguration();
          configuration.presentationMode = this.fullScreen
            ? WeSurveyPresentationMode.FullScreen
            : WeSurveyPresentationMode.HalfSheet;
          try {
            this.session = WeSurvey.present({
              uiContext: this.getUIContext(),
              url: this.url,
              configuration: configuration,
              onEvent: (event) => {
                this.log += `${event.type}\n`;
              },
            });
          } catch (error) {
            this.log += `${error}\n`;
          }
        })
      Button('Dismiss')
        .onClick(() => {
          this.session?.dismiss();
        })
      Text(this.log)
    }
    .padding(16)
  }
}
