import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { UIContext } from '@kit.ArkUI';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import common from '@ohos.app.ability.common';
import promptAction from '@ohos.promptAction';
import workScheduler from '@ohos.resourceschedule.workScheduler';

const TAG: string = '[EatNotification]';
const DOMAIN_NUMBER: number = 0xFF00;

// 定义工作ID常量
const MORNING_NOTIFICATION_WORK_ID = 1001;
const NOON_NOTIFICATION_WORK_ID = 1002;
const EVENING_NOTIFICATION_WORK_ID = 1003;

// 定义通知参数接口
interface NotificationParameters {
  notificationType: string;
  title: string;
  content: string;
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 强制使用浅色模式，避免深色模式下字体颜色问题
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');

    // 在应用启动时设置定时通知
    this.setupScheduledNotifications();
    this.sendEatingNotification();
  }

  onDestroy(): void {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    //
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      hilog.info(0x0000, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onBackground');
  }

  // 设置定时通知
  private setupScheduledNotifications(): void {
    hilog.info(DOMAIN_NUMBER, TAG, '设置定时通知任务');
    
    // 直接设置各个时间点的通知
    this.setupMorningNotification();
    this.setupNoonNotification();
    this.setupEveningNotification();
    
    // 显示提示
    promptAction.showToast({
      message: '已设置每天8点、12点和20点自动通知提醒',
      duration: 3000
    });
  }
  
  // 设置早餐通知（8:00）
  private setupMorningNotification(): void {
    this.setupMealNotification(
      MORNING_NOTIFICATION_WORK_ID,
      'morning',
      '饮食提醒',
      '别忘记吃饭哦~',
      8,
      0
    );
  }
  
  // 设置午餐通知（12:00）
  private setupNoonNotification(): void {
    this.setupMealNotification(
      NOON_NOTIFICATION_WORK_ID,
      'noon',
      '饮食提醒',
      '记得吃饭！',
      12,
      0
    );
  }
  
  // 设置晚餐通知（20:00）
  private setupEveningNotification(): void {
    this.setupMealNotification(
      EVENING_NOTIFICATION_WORK_ID,
      'evening',
      '饮食提醒',
      '嘿！吃了吗。',
      20,
      0
    );
  }
  
  // 统一设置餐饮通知方法
  private setupMealNotification(
    workId: number,
    notificationType: string,
    title: string,
    content: string,
    hour: number,
    minute: number
  ): void {
    try {
      // 计算下一个触发时间
      const now = new Date();
      const triggerTime = new Date();
      triggerTime.setHours(hour, minute, 0, 0);
      
      // 如果今天的触发时间已过，则设置为明天
      if (now > triggerTime) {
        triggerTime.setDate(triggerTime.getDate() + 1);
      }
      
      hilog.info(DOMAIN_NUMBER, TAG, `设置通知触发时间: ${triggerTime.toLocaleString()}`);
      
      // 创建工作信息
      const workInfo: workScheduler.WorkInfo = {
        workId: workId,
        networkType: workScheduler.NetworkType.NETWORK_TYPE_ANY,
        bundleName: this.context.abilityInfo.bundleName,
        abilityName: this.context.abilityInfo.name,
        parameters: {
          notificationType: notificationType,
          title: title,
          content: content,
          triggerTimeStr: triggerTime.toLocaleString()
        }
      };
      
      // 使用仅有一个参数的startWork方法
      try {
        // 开始工作调度
        workScheduler.startWork(workInfo);
        hilog.info(DOMAIN_NUMBER, TAG, `工作已调度，ID: ${workId}, 类型: ${notificationType}, 触发时间: ${triggerTime.toLocaleString()}`);
      } catch (err) {
        hilog.error(DOMAIN_NUMBER, TAG, `调度工作失败: ${JSON.stringify(err)}`);
      }
    } catch (error) {
      hilog.error(DOMAIN_NUMBER, TAG, `设置餐饮通知失败: ${JSON.stringify(error)}`);
    }
  }
  
  // 当workScheduler触发时处理工作的方法
  public onWorkStart(workInfo: workScheduler.WorkInfo): void {
    hilog.info(DOMAIN_NUMBER, TAG, `工作开始，ID: ${workInfo.workId}`);
    
    try {
      if (workInfo.parameters) {
        // 使用Record<string, string>代替any类型
        const params = workInfo.parameters as Record<string, string>;
        const notificationType = params.notificationType || '';
        const title = params.title || '饮食提醒';
        const content = params.content || '记得吃饭';
        
        // 发送通知
        this.sendNotification(workInfo.workId, title, content);
        hilog.info(DOMAIN_NUMBER, TAG, `已发送${notificationType}通知`);
      }
    } catch (error) {
      hilog.error(DOMAIN_NUMBER, TAG, `处理工作失败: ${JSON.stringify(error)}`);
    }
  }
  
  // 发送通知
  private sendNotification(id: number, title: string, content: string): void {
    // 构建通知请求
    const notificationRequest: notificationManager.NotificationRequest = {
      id: id,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: title,
          text: content,
          additionalText: '食物记录应用提醒'
        }
      }
    };

    try {
      // 发送通知
      notificationManager.publish(notificationRequest);
      hilog.info(DOMAIN_NUMBER, TAG, `通知发送成功，ID: ${id}`);
    } catch (err) {
      hilog.error(DOMAIN_NUMBER, TAG, `发送通知失败: ${JSON.stringify(err)}`);
    }
  }
  
  // 手动发送通知的接口 - 可供页面调用
  sendEatingNotification(): void {
    // 根据当前时间决定发送什么通知
    const currentHour = new Date().getHours();
    let title = '饮食提醒';
    let content = '';
    let id = 0;

    if (currentHour < 10) {
      // 早上
      content = '别忘记吃饭哦~';
      id = 1;
    } else if (currentHour < 14) {
      // 中午
      content = '记得吃饭！';
      id = 2;
    } else {
      // 晚上
      content = '嘿！吃了吗。';
      id = 3;
    }

    // 发送通知
    this.sendNotification(id, title, content);
    
    // 显示Toast
    promptAction.showToast({ 
      message: '发送通知成功',
      duration: 2000
    });
  }
}