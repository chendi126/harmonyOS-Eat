import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { router } from '@kit.ArkUI';
import curve from '@ohos.curves';
import dataPreferences from '@ohos.data.preferences';

interface Image_food { url: string, name:string }

@Entry
@Component
export struct Morning {
  @State message: string = '早饭';
  //@State food_try: string[] = ['app.media.1','app.media.2','app.media.3','app.media.4','app.media.5','app.media.6']
  /*@State food:Image_food[] = [
    { url: 'app.media.1', name:'面包'},
    { url: 'app.media.2', name:'手抓饼'},
    { url: 'app.media.3', name:'手抓饼'},
    { url: 'app.media.4', name:'豆浆'},
    { url: 'app.media.5', name:'包子'},
    { url: 'app.media.6', name:'饼干'}
  ]*/
  //转化为固定图片
  @State food: string[]=[];

  //抽取时显示的文字
  @State text_see: string[]=['这个看起来很美味！','哇！一定很好吃吧！','你会准备好征服世界！',
    '大自然的美味','受欢迎是很合理的事','无敌之身！','消灭一切吧','我来主宰世界','代表身体吃掉你！',
    "这香气已经突破次元壁了！","美味到足以引发宇宙大爆炸！","吃一口就能获得超能力！"]
  @State text_image: string[]=['(￣▽￣)／','(oﾟ▽ﾟ)o  ','ヾ(◍°∇°◍)ﾉﾞ','ヾ(๑╹◡╹)ﾉ"',
    '(◕ᴗ◕✿)','(ૢ˃ꌂ˂⁎)','φ(≧ω≦*)♪ ','★´∀｀★  ','ψ(｀∇´)ψ','(☆^O^☆)','ﾍ(ﾟ∀ﾟﾍ)ｱﾋｬ ','[]~(￣▽￣)~*','0＾）吞！']
  //生成文字随机序号
  @State randomIndex_text_see: number =-1
  @State randomIndex_text_image: number =-1


  //控制弹窗显隐
  @State maskOpacity: number = 0 //透明度
  @State maskZIndex: number = -1 //控制层级
  @State resultImgOpacity: number = 0 // 结果图片透明度
  @State resultImgScale: number = 0.8 // 结果图片缩放

  //控制弹窗缩放动画大小
  @State maskImgX: number = 0//水平缩放比
  @State maskImgY: number = 0//垂直缩放比

  // 盘子动画相关状态
  @State plateOpacity: number = 0 // 盘子透明度
  @State plateScale: number = 0.8 // 盘子缩放
  @State platePosY: number = 300 // 盘子位置Y

  // 盖子动画相关状态
  @State coverOpacity: number = 0 // 盖子透明度
  @State coverScale: number = 1.2 // 盖子缩放
  @State coverPosX: number = 50 // 盖子位置X
  @State coverPosY: number = 100 // 盖子位置Y
  @State coverRotate: number = -20 // 盖子旋转角度

  // 图片动画相关状态
  @State imageOpacity: number = 0 // 图片透明度
  @State imageScale: number = 0.8 // 图片缩放
  @State imageY: number = 260 // 图片Y位置

  // 文字动画状态
  @State textY: number = -50 // 文字Y位置偏移
  @State textOpacity: number = 0 // 文字透明度
  @State textScale: number = 0.8 // 文字缩放
  @State buttonY: number = 30 // 按钮Y位置偏移

  // 动画控制
  @State animationPlaying: boolean = false
  private animationTimer: number | null = null
  private isPageVisible: boolean = true

  //食物序号
  @State randomIndex: number = -1 //表示未开始

  //自主选择图片
  @State imgDatas: string[] = [];
  //自主选择图片的数量
  @State count: number = 0
  @State imageDate_count: number = 0

  @State randomImage: string | null = null;

  @State offsetX: number = 0;
  @State positionX: number = 0;
  
  // 用于保存图片的偏好设置
  private readonly IMG_STORAGE_KEY: string = 'saved_images';
  private prefs: dataPreferences.Preferences | null = null;
  
  async aboutToAppear() {
    // 初始化页面可见标志
    this.isPageVisible = true;
    
    // 初始化偏好设置
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this), 'imageData');
      // 加载保存的图片
      const savedImages = await this.prefs.get(this.IMG_STORAGE_KEY, '') as string;
      if (savedImages) {
        try {
          this.imgDatas = JSON.parse(savedImages);
          this.count = this.imgDatas.length;
          console.info('成功加载保存的图片，数量：' + this.count);
        } catch (e) {
          console.error('解析保存的图片数据失败：' + JSON.stringify(e));
        }
      }
    } catch (err) {
      console.error(`初始化偏好设置失败: ${JSON.stringify(err)}`);
    }
  }
  
  // 页面显示时触发
  onPageShow() {
    this.isPageVisible = true;
  }
  
  // 页面隐藏时触发
  onPageHide() {
    this.isPageVisible = false;
    
    // 停止所有动画
    if (this.animationTimer !== null) {
      clearTimeout(this.animationTimer);
      this.animationTimer = null;
    }
    
    // 重置动画状态
    this.animationPlaying = false;
  }
  
  // 获取照片url集
  getAllImg() {
    try {
      let PhotoSelectOptions:photoAccessHelper.PhotoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      PhotoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      PhotoSelectOptions.maxSelectNumber = 100;
      let photoPicker:photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      photoPicker.select(PhotoSelectOptions).then(async (PhotoSelectResult:photoAccessHelper.PhotoSelectResult) => {
        this.imgDatas = PhotoSelectResult.photoUris;
        this.count = this.imgDatas.length;
        console.info('PhotoViewPicker.select successfully, PhotoSelectResult uri: ' + JSON.stringify(PhotoSelectResult));
        
        // 保存选择的图片
        if (this.prefs) {
          try {
            await this.prefs.put(this.IMG_STORAGE_KEY, JSON.stringify(this.imgDatas));
            await this.prefs.flush();
            console.info('成功保存图片数据');
          } catch (e) {
            console.error('保存图片数据失败：' + JSON.stringify(e));
          }
        }
      }).catch((err:Error) => {
        let message = (err as BusinessError).message;
        let code = (err as BusinessError).code;
        console.error(`PhotoViewPicker.select failed with. Code: ${code}, message: ${message}`);
      });
    } catch (err) {
      let message = (err as BusinessError).message;
      let code = (err as BusinessError).code;
      console.error(`PhotoViewPicker failed with. Code: ${code}, message: ${message}`);    
    }
  }

  //抽取图片
  getRandomImage(): void {
    if (this.imgDatas.length === 0) {
      console.info('没有图片可供选择');
      return;
    }

    // 生成一个随机索引
    let randomIndex = Math.floor(Math.random() * this.imgDatas.length);
    this.randomImage = this.imgDatas[randomIndex];
    console.info('随机抽取的图片URL：', this.randomImage);

    // 开始盘子动画
    this.startPlateAnimation();
  }

  // 盘子和盖子动画
  startPlateAnimation() {
    // 如果页面不可见或动画已经在播放，不启动新动画
    if (!this.isPageVisible || this.animationPlaying) {
      return;
    }
    
    // 初始化动画状态
    this.animationPlaying = true;

    // 清除可能存在的之前的动画定时器
    if (this.animationTimer !== null) {
      clearTimeout(this.animationTimer);
      this.animationTimer = null;
    }

    // 重置所有动画状态
    this.plateOpacity = 0;
    this.plateScale = 0.8;
    this.platePosY = 300;

    this.coverOpacity = 0;
    this.coverScale = 1.2;
    this.coverPosX = 40;
    this.coverPosY = 100;
    this.coverRotate = -20;

    this.imageOpacity = 0;
    this.imageScale = 0.8;

    this.textY = -50;
    this.textOpacity = 0;
    this.textScale = 0.8;
    this.buttonY = 50;
    this.resultImgOpacity = 0;
    this.resultImgScale = 0.8;

    // 创建贝塞尔曲线实例
    let easeInOut = curve.cubicBezier(0.42, 0, 0.58, 1);
    let elasticCurve = curve.cubicBezier(0.2, 0.5, 0.1, 1.5);

    // 步骤1：盘子出现
    animateTo({
      duration: 400,
      curve: easeInOut,
    }, () => {
      this.plateOpacity = 1;
      this.plateScale = 1;
    });

    // 步骤2：盖子从左上角滑入，盖住盘子
    setTimeout(() => {
      animateTo({
        duration: 600,
        curve: easeInOut,
      }, () => {
        this.coverOpacity = 1;
        this.coverPosX = 120;
        this.coverPosY = 270;
        this.coverRotate = 0;
        this.coverScale = 1;
      });
    }, 400);

    // 步骤3：（等待一会儿，制造悬念）

    // 步骤4：盖子掀开，向左上角移动
    setTimeout(() => {
      animateTo({
        duration: 800,
        curve: elasticCurve,
      }, () => {
        this.coverRotate = -30;
        this.coverPosX = 0;
        this.coverPosY = 80;
        this.coverScale = 0.9;
      });
    }, 1500);

    // 步骤5：图片显示在盘子上
    setTimeout(() => {
      animateTo({
        duration: 400,
        curve: easeInOut,
      }, () => {
        this.imageOpacity = 1;
        this.imageScale = 1;
      });
    }, 1800);

    // 步骤6：切换到弹窗，隐藏盘子动画层，显示结果弹窗
    setTimeout(() => {
      this.randomIndex_text_see = Math.floor(Math.random() * this.text_see.length);
      this.randomIndex_text_image = Math.floor(Math.random() * this.text_image.length);

      // 慢慢隐藏盘子动画
      animateTo({
        duration: 300,
        curve: easeInOut,
      }, () => {
        this.plateOpacity = 0;
        this.coverOpacity = 0;
        this.imageOpacity = 0;
      });

      // 显示弹窗
      setTimeout(() => {
        this.maskOpacity = 1;
        this.maskZIndex = 99;

        // 弹窗内容动画
        animateTo({
          duration: 600,
          curve: curve.cubicBezier(0.2, 0.5, 0.1, 1.2), // 弹性效果
        }, () => {
          this.resultImgOpacity = 1;
          this.resultImgScale = 1;
          this.textY = 0;
          this.textOpacity = 1;
          this.textScale = 1;
          this.buttonY = 0;
        });
      }, 300);
    }, 2400);
  }

  build() {
    Stack() {

      // 初始布局
      Column() {
        Scroll(){
          Column() {
            Grid() {
              //用户自主选择的图片
              ForEach(this.imgDatas, (item: string, index: number) => {
                GridItem() {
                  Stack() {
                    // 图片
                    Image(item)
                      .width(80)
                      .height(80)
                      .borderRadius(8)
                      .margin(8)
                      .objectFit(ImageFit.Cover)
                    
                    // 右上角删除按钮
                    Button({ type: ButtonType.Circle }) {
                      Text('×')
                        .fontSize(16)
                        .fontColor('#fff')
                        .textAlign(TextAlign.Center)
                        .width('100%')
                        .height('100%')
                        .align(Alignment.Center)
                    }
                    .width(22)
                    .height(22)
                    .backgroundColor('#ff4d4f')
                    .borderRadius(11)
                    .position({ x: 66, y: 0 })
                    .shadow({ radius: 2, color: '#ffb3b3' })
                    .onClick(async () => {
                      // 删除当前图片
                      this.imgDatas.splice(index, 1);
                      // 创建新数组以更新UI
                      this.imgDatas = [...this.imgDatas];
                      this.count = this.imgDatas.length;
                      
                      // 保存更新后的图片列表
                      if (this.prefs) {
                        try {
                          await this.prefs.put(this.IMG_STORAGE_KEY, JSON.stringify(this.imgDatas));
                          await this.prefs.flush();
                          console.info('成功更新保存的图片数据');
                        } catch (e) {
                          console.error('保存更新后的图片数据失败：' + JSON.stringify(e));
                        }
                      }
                    })
                  }
                }
              }, (item: string): string => item)
            }
            .columnsTemplate('1fr 1fr 1fr')
            .columnsGap(8)
            .rowsGap(8)
            .padding(16)
          }
        }
        .height('75%')
        .width('100%')
        .scrollable(ScrollDirection.Vertical)
        .edgeEffect(EdgeEffect.Spring)
        .backgroundColor('rgba(255,229,204,0.90)')
        // 设置顶部绘制延伸到状态栏
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])

        Row() {
          Image($r('app.media.ic_arrow_left'))
            .width(36)
            .height(36)
            .margin(16)
            .onClick(() => { router.back()})

          Blank()

          Image($r('app.media.ic_public_add_norm_filled'))
            .width(36)
            .height(36)
            .margin(16)
            .onClick(() => {
              this.getAllImg();
              this.count = this.imgDatas.length;
            })
        }
        .width('100%')

        Button('开始抽取')
          .width(200)
          .height(50)
          .margin({ top: 20, bottom: 30 })
          .backgroundColor('rgba(255,165,0,0.9)')
          .backdropBlur(10)
          .borderRadius(25)
          .fontColor('#fff')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .shadow({ radius: 8, color: 'rgba(255,165,0,0.4)' })
          .onClick(() => {
            this.getRandomImage();
          })
      }
      .height('100%')
      .width('100%')
      .backgroundColor('rgba(255,229,204,0.90)')
      //.backgroundColor('rgba(255,229,204,0.60)')
      // 设置底部绘制延伸到导航条
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      .backdropBlur(10)
      // 添加滑动手势
      .gesture(
        PanGesture()
          .onActionStart(() => {
            console.info('滑动开始');
          })
          .onActionUpdate((event?: GestureEvent) => {
            if (event) {
              animateTo({
                duration: 200,
                curve: curve.cubicBezier(0, 0, 1, 1),
              }, () => {
                this.offsetX = this.positionX + event.offsetX;
              });
            }
          })
          .onActionEnd(() => {
            if (this.offsetX > 100) { // 向右滑动超过阈值
              router.back(); // 返回上一页
            }
            this.positionX = 0;
            this.offsetX = 0;
          })
      )

      // 盘子与盖子动画层
      if (this.randomImage !== null && this.animationPlaying && this.isPageVisible) {
        // 盘子
        Image($r('app.media.panzi'))
          .width(240)
          .height(240)
          .position({ x: 80, y: this.platePosY })
          .scale({ x: this.plateScale, y: this.plateScale })
          .opacity(this.plateOpacity)
          .zIndex(98)

        // 被盘子盛着的图片
        if (this.randomImage !== null) {
          Image(this.randomImage)
            .width(160)
            .height(160)
            .borderRadius(16) // 改为方形圆角
            .position({ x: 120, y: this.imageY })
            .scale({ x: this.imageScale, y: this.imageScale })
            .opacity(this.imageOpacity)
            .zIndex(99)
        }

        // 盖子
        Image($r('app.media.panzi_gaizi'))
          .width(160)
          .height(160)
          .position({ x: this.coverPosX, y: this.coverPosY })
          .rotate({ angle: this.coverRotate })
          .scale({ x: this.coverScale, y: this.coverScale })
          .opacity(this.coverOpacity)
          .zIndex(100)
      }

      //抽取结果弹窗
      Column() {
        // 顶部文字区域
        Column() {
          Text(this.text_see[this.randomIndex_text_see])
            .fontColor('#f5ebcf')
            .fontSize(25)
            .fontWeight(FontWeight.Bolder)
            .margin({ bottom: 10 })
          Text(this.text_image[this.randomIndex_text_image])
            .fontColor('#f5ebcf')
            .fontSize(25)
            .fontWeight(FontWeight.Bolder)
        }
        .position({ y: this.textY })
        .opacity(this.textOpacity)
        .scale({ x: this.textScale, y: this.textScale })
        .animation({
          duration: 600,
          curve: curve.cubicBezier(0.2, 0.5, 0.1, 1.2)
        })
        .margin({ top: 60, bottom: 40 }) // 顶部边距，并与图片保持距离
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        
        // 中间空白区域，确保图片在屏幕正中央
        Blank()
          .height('20%')
        
        // 图片区域（在结果弹窗中居中显示）
        if (this.randomImage !== null) {
          Image(this.randomImage)
            .width(220)
            .height(220)
            .borderRadius(16)
            .objectFit(ImageFit.Cover)
            .opacity(this.resultImgOpacity)
            .scale({ x: this.resultImgScale, y: this.resultImgScale })
            .animation({
              duration: 600, 
              curve: curve.cubicBezier(0.2, 0.5, 0.1, 1.2)
            })
        }
        
        // 按钮区域与图片之间的空白
        Blank()
          .height('20%')
        
        // 底部按钮
        Button('干饭!')
          .width(200)
          .height(50)
          .fontSize(20)
          .backgroundColor('rgba(255,165,0,0.8)')
          .borderRadius(25)
          .fontColor('#fff')
          .fontWeight(FontWeight.Bolder)
          .shadow({ radius: 8, color: 'rgba(255,165,0,0.5)' })
          .opacity(this.textOpacity)
          .scale({ x: this.textScale, y: this.textScale })
          .animation({
            duration: 600,
            curve: curve.cubicBezier(0.2, 0.5, 0.1, 1.2)
          })
          .margin({ bottom: 60 })
          .onClick(() => {
            //点击弹窗消失
            this.maskOpacity = 0
            this.maskZIndex = -1
            // 重置动画
            this.animationPlaying = false;
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.SpaceEvenly) // 使用SpaceEvenly确保均匀分布
      .alignItems(HorizontalAlign.Center) // 确保所有内容水平居中对齐
      // 显隐
      .backgroundColor('rgba(0,0,0,0.85)')
      .opacity(this.maskOpacity)
      .zIndex(this.maskZIndex)
      // 动画时长
      .animation({ duration: 400 })
    }
    .width('100%')
    .height('100%')
    
    // 在这里可以关闭页面时停止动画
    .onDisAppear(() => {
      this.isPageVisible = false;
      this.animationPlaying = false;
      
      if (this.animationTimer !== null) {
        clearTimeout(this.animationTimer);
        this.animationTimer = null;
      }
    })
  }
}
