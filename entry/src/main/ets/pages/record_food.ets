import router from '@ohos.router';
import dataPreferences from '@ohos.data.preferences';
import promptAction from '@ohos.promptAction';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import common from '@ohos.app.ability.common';
import AppStorage from '@ohos.app.ability.common';


// 定义详细食物记录接口
export interface DetailFoodRecord {
  date: string;
  food: string;
  price: string;
  tags: string[];
  image: string | null; // 旧版单图片字段，保留用于兼容
  images: string[]; // 新增多图片数组
  description: string;
  autoTime: boolean;
  timestamp: string;
}

@Entry
@Component
export struct RecordFoodPage {
  @State record: DetailFoodRecord = {
    date: new Date().toLocaleDateString(),
    food: '',
    price: '',
    tags: [],
    image: null,
    images: [],
    description: '',
    autoTime: true,
    timestamp: new Date().getTime().toString()
  }

  // 从路由参数获取预选的食物名称
  @State selectedFood: string = '';

  // 标签列表
  private foodTags: string[] = [
    '早餐', '午餐', '晚餐', '夜宵',
    '零食', '饮料', '水果', '甜点',
    '快餐', '火锅', '烧烤', '海鲜',
    '家常菜', '面食', '米饭', '粥品',
    '西餐', '日料', '韩餐', '自制'
  ];

  // 选中的标签
  @State selectedTags: string[] = [];

  // 日期选择器
  @State showDatePicker: boolean = false;
  @State selectedDate: Date = new Date();

  // 数据库实例
  private prefs: dataPreferences.Preferences | null = null;
  private monsterPrefs: dataPreferences.Preferences | null = null;

  // 自动时间开关
  @State autoTimeEnabled: boolean = true;

  // 图片选择
  @State showImagePicker: boolean = false;

  aboutToAppear() {
    // 获取路由参数
    const params = router.getParams();
    // 使用类型断言和属性检查，避免使用索引访问
    if (params) {
      const selectedFood = (params as Record<string, string>).selectedFood;
      if (selectedFood) {
        this.selectedFood = selectedFood;
        this.record.food = this.selectedFood;
      }
    }

    // 初始化日期
    this.selectedDate = new Date(); // 确保selectedDate被初始化
    this.formatDate();

    // 初始化数据库
    this.initPreferences();
  }

  async initPreferences() {
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this), 'foodRecords');
      this.monsterPrefs = await dataPreferences.getPreferences(getContext(this), 'monsterData');
    } catch (err) {
      console.error(`初始化记录存储失败: ${JSON.stringify(err)}`);
    }
  }

  formatDate() {
    const date = this.autoTimeEnabled ? new Date() : this.selectedDate;
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    this.record.date = `${year}年${month}月${day}日`;

    // 如果是自动记录时间，使用当前时间戳
    // 如果是手动选择日期，使用所选日期的时间戳，但增加一个当前时间的偏移量确保排序顺序
    if (this.autoTimeEnabled) {
      this.record.timestamp = date.getTime().toString();
    } else {
      // 创建以选择的日期为基础的时间戳，但添加当前时间的毫秒部分作为偏移
      // 这样可以确保同一天的多个记录也能正确排序
      const now = new Date();
      const baseTimestamp = date.getTime(); // 选择日期的00:00:00时间戳
      const currentTimeOffset = (now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds()) * 1000 + now.getMilliseconds();
      this.record.timestamp = (baseTimestamp + currentTimeOffset).toString();
      console.info(`手动日期时间戳设置: 基础=${baseTimestamp}, 偏移=${currentTimeOffset}, 结果=${this.record.timestamp}`);
    }
  }

  toggleTag(tag: string) {
    if (this.selectedTags.includes(tag)) {
      this.selectedTags = this.selectedTags.filter(t => t !== tag);
    } else {
      this.selectedTags = this.selectedTags.concat([tag]);
    }
    this.record.tags = this.selectedTags;
  }

  // 选择图片
  async selectImage() {
    try {
      // 检查当前已有图片数量
      const currentImagesCount = this.record.images.length;
      if (currentImagesCount >= 9) {
        promptAction.showToast({ message: '最多只能添加9张图片' });
        return;
      }

      // 计算还可以选择的图片数量
      const remainingCount = 9 - currentImagesCount;

      let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = remainingCount; // 设置最大可选数量

      let photoPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoPicker.select(photoSelectOptions);

      if (result && result.photoUris && result.photoUris.length > 0) {
        // 处理所有选中的图片URI
        const selectedUris: string[] = [];
        result.photoUris.forEach((uri) => {
          if (uri) {
            selectedUris.push(uri);
          }
        });

        if (selectedUris.length > 0) {
          // 添加到现有图片数组中
          this.record.images = [...this.record.images, ...selectedUris];

          // 为了兼容性，同时设置第一张图片为image属性
          if (this.record.image === null && this.record.images.length > 0) {
            this.record.image = this.record.images[0];
          }

          promptAction.showToast({
            message: `成功添加${selectedUris.length}张图片`,
            duration: 1500
          });
        }
      }
    } catch (err) {
      console.error(`选择图片失败: ${JSON.stringify(err)}`);
      promptAction.showToast({ message: '选择图片失败' });
    }
  }

  // 删除指定索引的图片
  removeImage(index: number) {
    if (index >= 0 && index < this.record.images.length) {
      // 移除指定索引的图片
      this.record.images.splice(index, 1);
      // 强制更新状态
      this.record.images = [...this.record.images];

      // 更新image属性以保持兼容性
      if (this.record.images.length > 0) {
        this.record.image = this.record.images[0];
      } else {
        this.record.image = null;
      }

      promptAction.showToast({ message: '已删除图片' });
    }
  }

  // 更新怪兽状态 - 记录新的记账日期
  async updateMonsterStatus() {
    if (!this.monsterPrefs) return;

    try {
      // 更新上次记账日期为今天
      const today = new Date().toISOString().split('T')[0];

      // 保存数据
      await this.monsterPrefs.put('last_record_date', today);
      await this.monsterPrefs.put('monster_level', 0);
      await this.monsterPrefs.flush();

      console.info('已更新怪兽状态：记录了新交易');
    } catch (err) {
      console.error(`更新怪兽状态失败: ${JSON.stringify(err)}`);
    }
  }

  // 保存记录
  async saveRecord() {
    if (!this.prefs) {
      promptAction.showToast({
        message: '保存失败：数据存储未初始化',
        duration: 2000
      });
      return;
    }

    if (!this.record.food.trim()) {
      promptAction.showToast({
        message: '请输入食物名称',
        duration: 2000
      });
      return;
    }

    if (!this.record.price.trim() || !/^\d+(\.\d{0,2})?$/.test(this.record.price)) {
      promptAction.showToast({
        message: '请输入有效金额，支持小数点后两位',
        duration: 2000
      });
      return;
    }

    try {
      // 使用已经设置好的时间戳，如果没有则使用当前时间戳
      // formatDate()方法已经设置好了时间戳，这里不应该覆盖
      let uniqueId = this.record.timestamp;

      // 如果时间戳不存在（异常情况），才使用当前时间戳
      if (!uniqueId) {
        uniqueId = new Date().getTime().toString();
        this.record.timestamp = uniqueId;
      }

      console.info(`保存记录使用时间戳: ${uniqueId}, 日期: ${this.record.date}, 自动时间: ${this.record.autoTime}`);

      // 保存数据 - 使用带有record_前缀的键，确保统计页面能正确检索
      const recordKey = `record_${uniqueId}`;
      await this.prefs.put(recordKey, JSON.stringify(this.record));
      await this.prefs.flush();

      // 更新怪兽状态 - 记录新的记账日期
      await this.updateMonsterStatus();

      console.info(`成功保存记录 [${recordKey}]: ${JSON.stringify(this.record)}`);

      // 设置刷新标志，通知统计页面刷新数据
      AppStorage.Set('refreshStatisticsFlag', true);
      AppStorage.Set('lastRefreshTimestamp', Date.now());

      promptAction.showToast({
        message: '保存成功',
        duration: 1500
      });

      // 只返回首页，不跳转到统计页面
      setTimeout(() => {
        // 添加路由参数，确保返回首页时能够刷新统计数据
        router.replaceUrl({
          url: 'pages/Index',
          params: {
            refresh: true,
            timestamp: uniqueId, // 使用唯一ID确保刷新
            refreshStats: false, // 设置为false，不跳转到统计页面
            recordKey: recordKey // 传递记录键，便于快速定位
          }
        });
      }, 1000);
    } catch (err) {
      console.error(`保存记录失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '保存失败：' + (err ? '未知错误' : JSON.stringify(err)),
        duration: 3000
      });
    }
  }

  build() {
    Stack() {
      // 内容层
      Column() {
        // 顶部导航栏
        Row() {
          Blank()
          Blank()
          Blank()
          Text('记录美食')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 18 })

          Blank()

          Button('保存')
            .fontSize(16)
            .fontColor('#ffffff')
            .backgroundColor('#f35626')
            .borderRadius(18)
            .width(80)
            .height(36)
            .margin({ right: 16 })
            .shadow({
              radius: 2,
              color: 'rgba(243, 86, 38, 0.3)',
              offsetX: 0,
              offsetY: 2
            })
            .onClick(() => {
              animateTo({
                duration: 200,
                curve: Curve.EaseOut
              }, () => {
                // 按钮点击动画
              });
              this.saveRecord();
            })
        }
        .width('100%')
        .height(39.8)  //最佳
        //.height(45)
        .padding({ left: 8, right: 16 })
        .backgroundColor('rgba(255,229,204,0.60)')
        // 设置顶部绘制延伸到状态栏
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
        .backdropBlur(10)

        Scroll() {
          Column() {
            // 食物名称输入
            Column() {
              Text('今天吃了什么?')
                .fontSize(16)
                .fontColor('#666')
                .margin({ bottom: 12 })
                .alignSelf(ItemAlign.Start)

              TextInput({ placeholder: '输入食物名称', text: this.record.food })
                .width('100%')
                .height(50)
                .backgroundColor('#FFFFFF')
                .borderRadius(8)
                .fontSize(16)
                .padding({ left: 16, right: 16 })
                .shadow({
                  radius: 1,
                  color: 'rgba(0, 0, 0, 0.05)',
                  offsetX: 0,
                  offsetY: 1
                })
                .onChange((value: string) => {
                  this.record.food = value;
                })
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 金额输入
            Column() {
              Text('花费了多少?')
                .fontSize(16)
                .fontColor('#666')
                .margin({ bottom: 12 })
                .alignSelf(ItemAlign.Start)

              TextInput({ placeholder: '输入金额', text: this.record.price })
                .width('100%')
                .height(50)
                .backgroundColor('#FFFFFF')
                .borderRadius(8)
                .fontSize(16)
                .padding({ left: 16, right: 16 })
                .shadow({
                  radius: 1,
                  color: 'rgba(0, 0, 0, 0.05)',
                  offsetX: 0,
                  offsetY: 1
                })
                .inputFilter('^[0-9.]+$')  // 只允许输入数字和小数点
                .onChange((value: string) => {
                  // 先判断是否为有效输入
                  if (value === '') {
                    this.record.price = '';
                    return;
                  }

                  // 检查是否是有效金额，只允许小数点后两位
                  if (/^\d+(\.\d{0,2})?$/.test(value)) {
                    this.record.price = value;
                  } else {
                    // 如果输入不符合规则，尝试修正
                    const match = value.match(/^(\d+)(\.\d{0,2})?/);
                    if (match) {
                      this.record.price = match[0];
                    }
                  }
                })
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 标签选择
            Column() {
              Text('添加标签')
                .fontSize(16)
                .fontColor('#666')
                .margin({ bottom: 12 })
                .alignSelf(ItemAlign.Start)

              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                ForEach(this.foodTags, (tag: string) => {
                  Text(tag)
                    .fontSize(14)
                    .fontColor(this.selectedTags.includes(tag) ? '#ffffff' : '#333333')
                    .backgroundColor(this.selectedTags.includes(tag) ? '#f35626' : '#eeeeee')
                    .borderRadius(16)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .margin({ right: 8, bottom: 8 })
                    .shadow({
                      radius: this.selectedTags.includes(tag) ? 2 : 0,
                      color: 'rgba(0, 0, 0, 0.1)',
                      offsetX: 0,
                      offsetY: 1
                    })
                    .onClick(() => {
                      animateTo({
                        duration: 200,
                        curve: Curve.EaseOut
                      }, () => {
                        this.toggleTag(tag);
                      });
                    })
                })
              }
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 添加图片
            Column() {
              Row() {
                Text('添加美食照片')
                  .fontSize(16)
                  .fontColor('#666')

                Blank()

                Text(`${this.record.images.length}/9`)
                  .fontSize(14)
                  .fontColor('#666')
                  .margin({ right: 8 })

                Image($r('app.media.ic_public_add_norm_filled'))
                  .width(28)
                  .height(28)
                  .margin({ left: 8 })
                  .onClick(() => {
                    this.selectImage();
                  })
              }
              .width('100%')
              .margin({ bottom: 12 })

              if (this.record.images.length > 0) {
                Grid() {
                  ForEach(this.record.images, (imageUri: string, index: number) => {
                    GridItem() {
                      Stack() {
                        Image(imageUri)
                          .width('100%')
                          .height('100%')
                          .objectFit(ImageFit.Cover)
                          .borderRadius(8)

                        // 删除按钮
                        Image($r('app.media.ic_public_close_filled'))
                          .width(24)
                          .height(24)
                          .position({ x: '80%', y: '0%' })
                          .backgroundColor(Color.White)
                          .borderRadius(12)
                          .onClick(() => {
                            this.removeImage(index);
                          })
                      }
                      .width('100%')
                      .height('100%')
                    }
                    .width('30%')
                    .aspectRatio(1)
                    .margin(4)
                  })
                }
                .columnsTemplate('1fr 1fr 1fr')
                .rowsGap(10)
                .columnsGap(10)
                .width('100%')
              } else {
                Row() {
                  Text('点击右上角图标添加图片 (最多9张)')
                    .fontSize(14)
                    .fontColor('#999')
                }
                .width('100%')
                .height(120)
                .backgroundColor('#f7f7f7')
                .borderRadius(8)
                .justifyContent(FlexAlign.Center)
              }
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 添加描述
            Column() {
              Text('添加描述')
                .fontSize(16)
                .fontColor('#666')
                .margin({ bottom: 12 })
                .alignSelf(ItemAlign.Start)

              TextArea({ placeholder: '记录一下美食感受吧...', text: this.record.description })
                .width('100%')
                .height(120)
                .backgroundColor('#FFFFFF')
                .borderRadius(8)
                .fontSize(16)
                .padding(16)
                .onChange((value: string) => {
                  this.record.description = value;
                })
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 日期选择和自动记录时间开关
            Column() {
              Row() {
                Text('记录时间')
                  .fontSize(16)
                  .fontColor('#666')

                Blank()

                Text('自动记录')
                  .fontSize(14)
                  .fontColor('#666')
                  .margin({ right: 8 })

                Toggle({ type: ToggleType.Switch, isOn: this.autoTimeEnabled })
                  .width(40)
                  .height(20)
                  .selectedColor('#f35626')
                  .onChange((isOn: boolean) => {
                    this.autoTimeEnabled = isOn;
                    this.record.autoTime = isOn;
                    if (isOn) {
                      this.selectedDate = new Date();
                    }
                    this.formatDate();
                  })
              }
              .width('100%')
              .margin({ bottom: 12 })

              if (!this.autoTimeEnabled) {
                Row() {
                  Row() {
                    Image($r('app.media.day_13'))
                      .width(24)
                      .height(24)
                      .margin({ right: 8 })

                    Text(this.record.date || '选择日期')
                      .fontSize(16)
                      .fontColor('#333')
                  }
                  .width('90%')
                  .height(50)
                  .padding(16)
                  .backgroundColor('#f7f7f7')
                  .borderRadius(8)
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => {
                    this.getUIContext().showDatePickerDialog({
                      start: new Date('2020-01-01'),
                      end: new Date('2030-12-31'),
                      selected: this.selectedDate,
                      lunarSwitch: true, // 支持显示农历
                      showTime: false, // 不显示时间选择器
                      onDateAccept: (value: Date) => {
                        this.selectedDate = value;
                        this.formatDate(); // 这会同时更新日期显示和时间戳
                        console.info("选择日期: " + JSON.stringify(value) + ", 更新时间戳: " + this.record.timestamp);
                      },
                    });
                  })
                }
                .width('100%')
                .height(70)
                .backgroundColor('#f7f7f7')
                .borderRadius(8)
                .justifyContent(FlexAlign.Center)
              } else {
                Text(this.record.date)
                  .fontSize(16)
                  .fontColor('#333')
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(16)
                  .backgroundColor('#f7f7f7')
                  .borderRadius(8)
              }
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16, bottom: 100 })
          }
          .width('100%')
          .padding({ bottom: 100 })
          .alignItems(HorizontalAlign.Center)
        }
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      //.backgroundColor('rgba(255,229,204,0.60)')
      // 设置底部绘制延伸到导航条
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
    }
    .width('100%')
    .height('100%')
  }
} 