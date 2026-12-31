import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'CloseReading', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'CloseReading', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'CloseReading', 'Failed to load Index. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'CloseReading', 'Loaded Index');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'CloseReading', 'Window stage destroyed');
  }
}
