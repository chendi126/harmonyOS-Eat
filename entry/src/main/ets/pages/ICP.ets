import webview from '@ohos.web.webview';

@Entry
@Component
struct ICP {
  @State message: string = 'Hello World';
  @State web_view_controller: webview.WebviewController = new webview.WebviewController();
  build() {
    RelativeContainer() {
      Text('icp备案号')
        .fontSize(25)
        .fontWeight(800)
        .onClick(() => {
          this.web_view_controller.loadUrl('https://beian.miit.gov.cn')
        })
      Web({ src: "https://beian.miit.gov.cn", controller: this.web_view_controller})
    }
    .height('100%')
    .width('100%')
  }
}