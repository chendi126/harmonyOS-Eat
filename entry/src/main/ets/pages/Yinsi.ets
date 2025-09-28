import webview from '@ohos.web.webview';

@Entry
@Component
struct ICP {
  @State message: string = 'Hello World';
  @State web_view_controller: webview.WebviewController = new webview.WebviewController();
  build() {
    RelativeContainer() {
      Text('隐私政策')
        .fontSize(25)
        .fontWeight(800)
        .onClick(() => {
          this.web_view_controller.loadUrl('https://agreement-drcn.hispace.dbankcloud.cn/index.html?lang=zh&agreementId=1605248886450988096')
        })
      Web({ src: "https://agreement-drcn.hispace.dbankcloud.cn/index.html?lang=zh&agreementId=1605248886450988096", controller: this.web_view_controller})

    }
    .height('100%')
    .width('100%')
  }
}