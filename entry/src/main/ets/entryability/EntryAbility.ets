import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window, router } from '@kit.ArkUI';
import notificationManager from '@ohos.notificationManager';

const DOMAIN = 0x0000;

class NotificationBasic {
  title: string;
  text: string;
  additionalText: string;
  constructor(title: string, text: string, additionalText: string) {
    this.title = title;
    this.text = text;
    this.additionalText = additionalText;
  }
}

class NotificationContentObj {
  notificationContentType: notificationManager.ContentType;
  normal?: NotificationBasic;
  constructor(type: notificationManager.ContentType, normal: NotificationBasic) {
    this.notificationContentType = type;
    this.normal = normal;
  }
}

class NotificationReq {
  id?: number;
  content: NotificationContentObj;
  slotType?: number;
  constructor(id: number, content: NotificationContentObj, slotType?: number) {
    this.id = id;
    this.content = content;
    this.slotType = slotType;
  }
}

class PageArgs {
  title: string;
  content: string;
  constructor(title: string, content: string) {
    this.title = title;
    this.content = content;
  }
}

class RouteOptions implements router.RouterOptions {
  url: string;
  params?: Object;
  constructor(url: string, params?: Object) {
    this.url = url;
    this.params = params;
  }
}

export default class EntryAbility extends UIAbility {
  private targetPage: string = 'pages/Index';
  private pageParams: PageArgs = new PageArgs('', '');
  private windowStage?: window.WindowStage;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    
    let params = want.parameters;
    if (params !== undefined && params.action === 'ALARM_RING') {
      this.targetPage = 'pages/AlarmRingPage';
      let titleVal = params.title !== undefined ? params.title as string : '';
      let contentVal = params.content !== undefined ? params.content as string : '';
      this.pageParams = new PageArgs(titleVal, contentVal);

      // 同步发送横幅通知（冷启动时）
      try {
        let basicContent = new NotificationBasic(titleVal, contentVal, '⏰ 闹钟提醒');
        let notifContent = new NotificationContentObj(
          notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          basicContent
        );
          let notificationRequest = new NotificationReq(
            Math.floor(Math.random() * 100000),
            notifContent,
            notificationManager.SlotType.SOCIAL_COMMUNICATION
          );
          notificationManager.publish(notificationRequest as notificationManager.NotificationRequest);
      } catch (e) {
        hilog.error(DOMAIN, 'testTag', 'Failed to publish banner notification on create. Cause: %{public}s', JSON.stringify(e));
      }
    }
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    let params = want.parameters;
    if (params !== undefined && params.action === 'ALARM_RING') {
      if (this.windowStage !== undefined) {
        try {
          let mainWindow = this.windowStage.getMainWindowSync();
          let uiContext = mainWindow.getUIContext();
          let uiRouter = uiContext.getRouter();
          let titleVal = params.title !== undefined ? params.title as string : '';
          let contentVal = params.content !== undefined ? params.content as string : '';
          let pageArgs = new PageArgs(titleVal, contentVal);
          
          let routerOptions = new RouteOptions('pages/AlarmRingPage', pageArgs);
          uiRouter.pushUrl(routerOptions).catch((err: Error) => {
            hilog.error(DOMAIN, 'testTag', 'Failed to pushUrl. Cause: %{public}s', JSON.stringify(err));
          });
          
          // 同步发送横幅通知
          try {
            let basicContent = new NotificationBasic(titleVal, contentVal, '⏰ 闹钟提醒');
            let notifContent = new NotificationContentObj(
              notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
              basicContent
            );
        let notificationRequest = new NotificationReq(
          Math.floor(Math.random() * 100000),
          notifContent,
          notificationManager.SlotType.SOCIAL_COMMUNICATION
        );
        notificationManager.publish(notificationRequest as notificationManager.NotificationRequest);
          } catch (e) {
            hilog.error(DOMAIN, 'testTag', 'Failed to publish banner notification. Cause: %{public}s', JSON.stringify(e));
          }
        } catch (e) {
          hilog.error(DOMAIN, 'testTag', 'Failed to get window or context. Cause: %{public}s', JSON.stringify(e));
        }
      }
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    this.windowStage = windowStage;

    AppStorage.setOrCreate('title', this.pageParams.title);
    AppStorage.setOrCreate('content', this.pageParams.content);

    windowStage.loadContent(this.targetPage, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');

      try {
        notificationManager.requestEnableNotification(this.context).then(() => {
          hilog.info(DOMAIN, 'testTag', 'Notification permission requested.');
          // 主动注册 Slot 以确保系统的实况窗/横幅通知能正常显示
          notificationManager.addSlot(notificationManager.SlotType.SOCIAL_COMMUNICATION).catch((e: Error) => {
             hilog.warn(DOMAIN, 'testTag', 'Add slot failed or already exists: %{public}s', JSON.stringify(e));
          });
        }).catch((e: Error) => {
          hilog.error(DOMAIN, 'testTag', 'Notification permission request failed: %{public}s', JSON.stringify(e));
        });
      } catch (e) {
        // ignore
      }
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}