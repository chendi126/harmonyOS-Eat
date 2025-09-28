import router from '@ohos.router';
import curve from '@ohos.curves';
import promptAction from '@ohos.promptAction';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import common from '@ohos.app.ability.common';
import { fileIo } from '@kit.CoreFileKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { fileUri } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';
import display from '@ohos.display';
import fs from '@ohos.file.fs';

// 定义分享选项接口
interface ShareOptions {
  targetBundle?: string;
  targetClass?: string;
  selectionMode?: systemShare.SelectionMode;
  previewMode?: systemShare.SharePreviewMode;
}

// 定义渲染画布选项接口
interface CanvasRenderingOptions {
  width: number;
  height: number;
  format?: string;
  quality?: number;
}

// 定义详细食物记录接口
interface DetailFoodRecord {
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
export struct RecordDetailPage {
  @State record: DetailFoodRecord = {
    date: '',
    food: '',
    price: '',
    tags: [],
    image: null,
    images: [],
    description: '',
    autoTime: true,
    timestamp: ''
  }

  // 图片查看器
  @State showImageViewer: boolean = false;
  @State currentImageIndex: number = 0;
  
  // 分享状态
  @State isSharing: boolean = false;
  
  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params && params.recordDetail) {
      try {
        // 定义解析后的对象类型，避免隐式any
        interface ParsedRecord {
          date?: string;
          food?: string;
          price?: string;
          tags?: string[];
          image?: string | null;
          images?: string[];
          description?: string;
          autoTime?: boolean;
          timestamp?: string;
        }

        // 显式添加类型声明
        const parsed = JSON.parse(params.recordDetail) as ParsedRecord;

        // 确保所有属性都存在并正确
        this.record = {
          date: parsed.date || '',
          food: parsed.food || '',
          price: parsed.price || '',
          tags: Array.isArray(parsed.tags) ? parsed.tags : [],
          image: parsed.image || null,
          images: Array.isArray(parsed.images) ? parsed.images : [],
          description: parsed.description || '',
          autoTime: parsed.autoTime !== undefined ? parsed.autoTime : true,
          timestamp: parsed.timestamp || new Date().getTime().toString()
        };
      } catch (e) {
        console.error(`解析记录详情失败: ${JSON.stringify(e)}`);
      }
    }
  }

  // 打开图片查看器
  openImageViewer(index: number) {
    this.currentImageIndex = index;
    this.showImageViewer = true;
  }

  // 直接分享记录
  async shareRecord() {
    if (this.isSharing) {
      return; // 防止重复点击
    }
    
    this.isSharing = true;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      
      // 构建分享文本，包含更丰富的信息
      let shareText = `我吃了${this.record.food}，价格是${this.record.price}元。`;
      
      // 添加日期信息
      if (this.record.date) {
        shareText += `\n日期：${this.record.date}`;
      }
      
      // 添加标签信息
      if (this.record.tags && this.record.tags.length > 0) {
        shareText += `\n标签：${this.record.tags.join('、')}`;
      }
      
      // 添加描述信息
      if (this.record.description) {
        shareText += `\n${this.record.description}`;
      }
      
      // 添加应用标识（可选）
      shareText += '\n\n——来自"吃了吗"应用';
      
      // 创建分享数据
      let shareData: systemShare.SharedData;
      
      // 处理图片路径
      let imagePaths: string[] = [];
      
      if (this.record.images && this.record.images.length > 0) {
        imagePaths = [...this.record.images]; // 复制所有图片路径
      } else if (this.record.image) {
        imagePaths = [this.record.image]; // 兼容旧版本单图片
      }
      
      try {
        if (imagePaths.length > 0) {
          // 有图片时分享图片和文字
          const imageType = utd.getUniformDataTypeByFilenameExtension('.jpg', utd.UniformDataType.IMAGE);
          
          if (imagePaths.length === 1) {
            // 单图片分享
            shareData = new systemShare.SharedData({
              utd: imageType,
              uri: imagePaths[0],
              title: `${this.record.food}的美食记录`,
              description: shareText
            });
          } else {
            // 多图片分享，第一张作为主图
            shareData = new systemShare.SharedData({
              utd: imageType,
              uri: imagePaths[0],
              title: `${this.record.food}的美食记录`,
              description: shareText
            });
            
            // 添加其他图片
            for (let i = 1; i < imagePaths.length; i++) {
              shareData.addRecord({
                utd: imageType,
                uri: imagePaths[i],
                title: `${this.record.food}的美食照片${i+1}`,
                description: `照片${i+1}`
              });
            }
          }
          
          // 添加文本记录
          shareData.addRecord({
            utd: utd.UniformDataType.TEXT,
            content: shareText,
            title: '美食记录',
            description: this.record.description || '分享自我的美食记录'
          });
        } else {
          // 无图片时只分享文字
          shareData = new systemShare.SharedData({
            utd: utd.UniformDataType.TEXT,
            content: shareText,
            title: `${this.record.food}的美食记录`,
            description: this.record.description || ''
          });
        }
      } catch (err) {
        console.error(`创建图片分享数据失败: ${JSON.stringify(err)}`);
        // 备选：如果图片分享失败，回退到纯文本分享
        shareData = new systemShare.SharedData({
          utd: utd.UniformDataType.TEXT,
          content: shareText,
          title: `${this.record.food}的美食记录`,
          description: this.record.description || ''
        });
      }
      
      // 创建分享控制器
      const shareController = new systemShare.ShareController(shareData);
      
      // 显示系统分享面板
      try {
        await shareController.show(context, {
          selectionMode: systemShare.SelectionMode.SINGLE,
          previewMode: systemShare.SharePreviewMode.DETAIL
        });
        console.info('系统分享面板已打开');
      } catch (error) {
        const err = error as BusinessError;
        console.error(`分享失败: ${err.code}, ${err.message}`);
        promptAction.showToast({
          message: '分享失败',
          duration: 2000
        });
      }
    } catch (err) {
      console.error(`分享失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '分享失败',
        duration: 2000
      });
    } finally {
      this.isSharing = false;
    }
  }

  // 保存图片到相册
  async saveImageToGallery(uri: string) {
    try {
      // 创建photoAccessHelper实例
      let context = getContext(this) as common.UIAbilityContext;
      let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
      
      // 指定来源图片URI
      let srcFileUris: Array<string> = [uri];
      
      // 指定保存的图片配置
      let photoCreationConfigs: Array<photoAccessHelper.PhotoCreationConfig> = [
        {
          title: '美食照片', 
          fileNameExtension: 'jpg',
          photoType: photoAccessHelper.PhotoType.IMAGE,
          subtype: photoAccessHelper.PhotoSubtype.DEFAULT
        }
      ];
      
      // 显示保存对话框，获取目标URI
      let desFileUris: Array<string> = await phAccessHelper.showAssetsCreationDialog(srcFileUris, photoCreationConfigs);
      
      if (desFileUris && desFileUris.length > 0) {
        // 打开源文件和目标文件
        let desFile = await fileIo.open(desFileUris[0], fileIo.OpenMode.WRITE_ONLY);
        let srcFile = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
        
        // 复制文件内容
        await fileIo.copyFile(srcFile.fd, desFile.fd);
        
        // 关闭文件
        fileIo.closeSync(srcFile);
        fileIo.closeSync(desFile);
        
        // 提示用户保存成功
        promptAction.showToast({
          message: '图片已保存至相册',
          duration: 2000
        });
        console.info('图片保存成功: ' + desFileUris[0]);
      } else {
        console.info('用户取消了保存操作');
      }
    } catch (err) {
      console.error(`保存图片失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '保存图片失败',
        duration: 2000
      });
    }
  }

  build() {
    Stack() {
      // 内容层
      Column() {
        // 顶部导航栏
        Row() {
          Image($r('app.media.ic_arrow_left'))
            .width(28)
            .height(28)
            .margin({ left: 16 })
            .onClick(() => {
              router.back();
            })

          Text('记录详情')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 16 })

          Blank()

          // 添加分享按钮
          Image($r('app.media.ic_public_share_filled'))
            .width(28)
            .height(28)
            .margin({ right: 16 })
            .fillColor('#333333')
            .onClick(() => {
              this.shareRecord();
            })
        }
        .width('100%')
        .height(45)
        .padding({ left: 8, right: 16 })
        .backgroundColor('rgba(255,229,204,0.60)')
        // 设置顶部绘制延伸到状态栏
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
        .backdropBlur(10)

        Scroll() {
          Column() {
            // 日期
            Row() {
              Image($r('app.media.day_13'))
                .width(24)
                .height(24)
                .margin({ right: 12 })

              Text(this.record.date)
                .fontSize(18)
                .fontColor('#333')
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 食物名称和价格
            Row() {
              Column({ space: 8 }) {
                Row() {
                  Image($r('app.media.canjv'))
                    .width(24)
                    .height(24)
                    .margin({ right: 12 })

                  Text(this.record.food)
                    .fontSize(20)
                    .fontColor('#333')
                    .fontWeight(FontWeight.Bold)
                }

                Row() {
                  Image($r('app.media.money'))
                    .width(24)
                    .height(24)
                    .margin({ right: 12 })

                  Text(`${this.record.price} 元`)
                    .fontSize(18)
                    .fontColor('#f35626')
                    .fontWeight(FontWeight.Bold)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('90%')
            .padding(16)
            .borderRadius(12)
            .backgroundColor('rgba(255,255,255,0.8)')
            .backdropBlur(8)
            .margin({ top: 16 })

            // 标签
            if (this.record.tags && this.record.tags.length > 0) {
              Column() {
                Text('标签')
                  .fontSize(16)
                  .fontColor('#666')
                  .margin({ bottom: 12 })

                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(this.record.tags, (tag: string) => {
                    Text(tag)
                      .fontSize(14)
                      .fontColor('#ffffff')
                      .backgroundColor('#f35626')
                      .borderRadius(16)
                      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                      .margin({ right: 8, bottom: 8 })
                  })
                }
              }
              .width('90%')
              .padding(16)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.8)')
              .backdropBlur(8)
              .margin({ top: 16 })
              .alignItems(HorizontalAlign.Start)
            }

            // 图片
            if (this.record.images && this.record.images.length > 0) {
              Column() {
                Text('美食照片')
                  .fontSize(16)
                  .fontColor('#666')
                  .margin({ bottom: 12 })

                Grid() {
                  ForEach(this.record.images, (imageUri: string, index: number) => {
                    GridItem() {
                      Image(imageUri)
                        .width('100%')
                        .height('100%')
                        .objectFit(ImageFit.Cover)
                        .borderRadius(8)
                        .onClick(() => {
                          this.openImageViewer(index);
                        })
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
              }
              .width('90%')
              .padding(16)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.8)')
              .backdropBlur(8)
              .margin({ top: 16 })
              .alignItems(HorizontalAlign.Start)
            } else if (this.record.image) {
              // 兼容旧版本单图片
              Column() {
                Text('美食照片')
                  .fontSize(16)
                  .fontColor('#666')
                  .margin({ bottom: 12 })

                Image(this.record.image)
                  .width('100%')
                  .height(200)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)
                  .onClick(() => {
                    if (this.record.image !== null) {
                      this.record.images = [this.record.image];
                      this.openImageViewer(0);
                    }
                  })
              }
              .width('90%')
              .padding(16)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.8)')
              .backdropBlur(8)
              .margin({ top: 16 })
              .alignItems(HorizontalAlign.Start)
            }

            // 描述
            if (this.record.description) {
              Column() {
                Text('描述')
                  .fontSize(16)
                  .fontColor('#666')
                  .margin({ bottom: 12 })

                Text(this.record.description)
                  .fontSize(16)
                  .fontColor('#333')
                  .lineHeight(24)
              }
              .width('90%')
              .padding(16)
              .borderRadius(12)
              .backgroundColor('rgba(255,255,255,0.8)')
              .backdropBlur(8)
              .margin({ top: 16, bottom: 24 })
              .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .padding({ bottom: 24 })
          .alignItems(HorizontalAlign.Center)
        }
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('rgba(255,229,204,0.60)')
      // 设置底部绘制延伸到导航条
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

      // 添加图片查看器
      if (this.showImageViewer && this.record.images && this.record.images.length > 0) {
        ImageViewerComponent({
          showImageViewer: $showImageViewer,
          currentImageIndex: $currentImageIndex,
          images: this.record.images
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}

// 图片查看器组件
@Component
struct ImageViewerComponent {
  @Link showImageViewer: boolean;
  @Link currentImageIndex: number;
  images: string[] = [];

  // 保存图片到相册
  async saveImageToGallery(uri: string) {
    try {
      // 创建photoAccessHelper实例
      let context = getContext(this) as common.UIAbilityContext;
      let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
      
      // 指定来源图片URI
      let srcFileUris: Array<string> = [uri];
      
      // 指定保存的图片配置
      let photoCreationConfigs: Array<photoAccessHelper.PhotoCreationConfig> = [
        {
          title: '美食照片', 
          fileNameExtension: 'jpg',
          photoType: photoAccessHelper.PhotoType.IMAGE,
          subtype: photoAccessHelper.PhotoSubtype.DEFAULT
        }
      ];
      
      // 显示保存对话框，获取目标URI
      let desFileUris: Array<string> = await phAccessHelper.showAssetsCreationDialog(srcFileUris, photoCreationConfigs);
      
      if (desFileUris && desFileUris.length > 0) {
        // 打开源文件和目标文件
        let desFile = await fileIo.open(desFileUris[0], fileIo.OpenMode.WRITE_ONLY);
        let srcFile = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
        
        // 复制文件内容
        await fileIo.copyFile(srcFile.fd, desFile.fd);
        
        // 关闭文件
        fileIo.closeSync(srcFile);
        fileIo.closeSync(desFile);
        
        // 提示用户保存成功
        promptAction.showToast({
          message: '图片已保存至相册',
          duration: 2000
        });
        console.info('图片保存成功: ' + desFileUris[0]);
      } else {
        console.info('用户取消了保存操作');
      }
    } catch (err) {
      console.error(`保存图片失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '保存图片失败',
        duration: 2000
      });
    }
  }
  
  build() {
    Stack() {
      // 背景层 - 模糊效果
      Image(this.images[this.currentImageIndex])
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .blur(55)
        .brightness(0.6)

      // 内容层
      Column() {
        // 顶部导航栏
        Row() {
          Blank()
          
          Image($r('app.media.ic_public_close'))
            .width(30)
            .height(30)
            .margin({ right: 16, top: 10 })
            .fillColor('#FFFFFF')
            .onClick(() => {
              this.showImageViewer = false;
            })
        }
        .width('100%')
        .height(56)
        .padding({ left: 16 })
        
        // 图片显示区域
        Swiper() {
          ForEach(this.images, (imageUri: string) => {
            Column() {
              // 图片主体
              Image(imageUri)
                .width('100%')
                .objectFit(ImageFit.Contain)
                .borderRadius(12)
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          })
        }
        .index(this.currentImageIndex)
        .width('100%')
        .layoutWeight(1)
        .indicator(true) // 显示指示器
        .indicatorStyle({ // 指示器样式
          color: 'rgba(255, 255, 255, 0.4)',
          selectedColor: '#FFFFFF',
          size: 8,
          bottom: 15
        })
        .onChange((index: number) => {
          this.currentImageIndex = index;
        })
        
        // 底部操作栏
        Row() {
          Button() {
            Row() {
              Image($r('app.media.ic_gallery_create'))
                .width(22)
                .height(22)
                .margin({ right: 8 })
                .fillColor('#FFFFFF')
              
              Text('保存到相册')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Medium)
            }
          }
          .backgroundColor('#f35626')
          .borderRadius(24)
          .height(48)
          .padding({ left: 24, right: 24 })
          .shadow({
            radius: 12,
            color: 'rgba(243, 86, 38, 0.3)',
            offsetX: 0,
            offsetY: 3
          })
          .stateEffect(true)
          .onClick(() => {
            this.saveImageToGallery(this.images[this.currentImageIndex]);
          })
        }
        .width('100%')
        .height(80)
        .padding({ bottom: 20 })
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
} 