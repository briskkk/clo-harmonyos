import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0xF001;
const TAG = 'FamilyWealth';
const WINDOW_BACKGROUND_COLOR = '#F3EFE7';
const WINDOW_STATE_ABNORMAL = 1300002;

function isWindowStateAbnormal(error: BusinessError): boolean {
  return error.code === WINDOW_STATE_ABNORMAL;
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'setColorMode failed: %{public}s', JSON.stringify(error));
    }
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the page. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the page.');
      // setWindowBackgroundColor throws 1300002 while uiContent is still null.
      try {
        const mainWindow = windowStage.getMainWindowSync();
        mainWindow.setWindowBackgroundColor(WINDOW_BACKGROUND_COLOR);
      } catch (caught) {
        const error: BusinessError = caught as BusinessError;
        if (isWindowStateAbnormal(error)) {
          hilog.error(DOMAIN, TAG, 'Failed to set the window background color. Cause: %{public}s', JSON.stringify(error));
          return;
        }
        const failure: Error = error as Error;
        throw failure;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in setting the window background color.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onBackground');
  }
}
