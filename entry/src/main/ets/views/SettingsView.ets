import common from '@ohos.app.ability.common';
import { Database } from '../model/Database';
import { Task } from '../model/Task';
import { Goal } from '../model/Goal';
import { ReminderManager } from '../utils/ReminderManager';

@Component
export struct SettingsView {
  @State enableNotification: boolean = true;
  @State enableQuotes: boolean = true;
  private db: Database = Database.getInstance();

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    this.enableNotification = await this.db.isNotificationEnabled();
    this.enableQuotes = await this.db.isQuotesEnabled();
  }

  build() {
    Column() {
      Text('设置')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .width('100%')
        .padding({ left: 24, top: 16, bottom: 24 })

      List({ space: 16 }) {
        ListItem() {
          Row() {
            Column() {
              Text('日程提醒').fontSize(16).fontColor('#333333').fontWeight(FontWeight.Medium)
              Text('开启后将在日程开始前发送系统通知').fontSize(12).fontColor('#555555').margin({ top: 4 })
            }.alignItems(HorizontalAlign.Start)
            
            Toggle({ type: ToggleType.Switch, isOn: this.enableNotification })
              .selectedColor('#8EC8D0')
              .onChange(async (isOn: boolean) => {
                this.enableNotification = isOn;
                if (isOn) {
                  let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
                  let granted = await ReminderManager.requestNotificationPermission(context);
                  if (!granted) {
                    this.getUIContext().getPromptAction().showToast({ message: '您未授权通知权限，可能无法正常收到提醒' });
                  }
                }
                await this.db.setNotificationEnabled(isOn);
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.02)', offsetY: 2 })
        }

        ListItem() {
          Row() {
            Column() {
              Text('治愈语录').fontSize(16).fontColor('#333333').fontWeight(FontWeight.Medium)
              Text('完成打卡时随机推送温暖文案').fontSize(12).fontColor('#555555').margin({ top: 4 })
            }.alignItems(HorizontalAlign.Start)
            
            Toggle({ type: ToggleType.Switch, isOn: this.enableQuotes })
              .selectedColor('#8EC8D0')
              .onChange(async (isOn: boolean) => {
                this.enableQuotes = isOn;
                await this.db.setQuotesEnabled(isOn);
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.02)', offsetY: 2 })
        }


        ListItem() {
          Row() {
            Text('关于时屿').fontSize(16).fontColor('#333333').fontWeight(FontWeight.Medium)
            Text('v1.0.0').fontSize(14).fontColor('#555555')
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.02)', offsetY: 2 })
        }

        ListItem() {
          Row() {
            Text('清除本地数据').fontSize(16).fontColor('#FF8A8A').fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.02)', offsetY: 2 })
          .onClick(async () => {
            let tasks = await this.db.getTasks();
            for (let t of tasks) {
              await this.db.cancelTaskReminders(t);
            }
            this.db.saveTasks(new Array<Task>());
            this.db.saveGoals(new Array<Goal>());
            this.getUIContext().getPromptAction().showToast({ message: '本地数据已清空，请重启应用或切换页面刷新' });
          })
        }
      }
      .padding({ left: 16, right: 16 })
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5E6D3')
  }
}
