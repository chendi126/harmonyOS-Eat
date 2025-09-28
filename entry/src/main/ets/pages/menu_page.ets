import { router } from '@kit.ArkUI';
import dataPreferences from '@ohos.data.preferences';

const MENU_KEY = 'userMenuList';
const COLOR_LIST: string[] = ['#fff9e0', '#e0f7fa', '#ffe0e0', '#e8f5e9', '#f3e5f5'];

interface MenuItem {
  text: string;
  colorIdx: number;
}

@Entry
@Component
export struct MenuPage {
  @State menuList: MenuItem[] = []
  @State menuInput: string = ''
  private prefs: dataPreferences.Preferences | null = null;

  async aboutToAppear() {
    this.prefs = await dataPreferences.getPreferences(getContext(this), 'menuData');
    const raw = await this.prefs.get(MENU_KEY, '') as string;
    if (raw) {
      try {
        const arr: MenuItem[] = JSON.parse(raw);
        if (Array.isArray(arr)) {
          this.menuList = arr.map((item: MenuItem) => ({
            text: typeof item.text === 'string' ? item.text : '',
            colorIdx: typeof item.colorIdx === 'number' ? item.colorIdx : 0
          } as MenuItem));
        }
      } catch {}
    }
  }

  async saveMenuList() {
    if (!this.prefs) return;
    await this.prefs.put(MENU_KEY, JSON.stringify(this.menuList));
    await this.prefs.flush();
  }

  addMenu() {
    if (this.menuInput.trim().length > 0) {
      this.menuList.push({ text: this.menuInput.trim(), colorIdx: 0 } as MenuItem);
      this.menuInput = '';
      this.saveMenuList();
    }
  }

  deleteMenu(idx: number) {
    this.menuList.splice(idx, 1);
    this.saveMenuList();
  }

  changeCardColor(idx: number) {
    this.menuList[idx].colorIdx = (this.menuList[idx].colorIdx + 1) % COLOR_LIST.length;
    this.menuList = [...this.menuList];
    this.saveMenuList();
  }

  build() {
    Column() {
      // 顶部标题和返回按钮
      Row() {
        Button('< 返回')
          .fontSize(16)
          .width(80)
          .height(40)
          .margin({ left: 10, top: 16, bottom: 12 })
          .backgroundColor('#fff9e0')
          .borderRadius(20)
          .shadow({ radius: 4, color: '#ffe0b2' })
          .onClick(() => { router.back() })
        Blank()
        Text('菜单管理')
          .fontSize(28)
          .fontWeight(FontWeight.Bolder)
          .fontColor('#ff9800')
          .textAlign(TextAlign.Center)
        Blank()
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 菜单录入区
      Row() {
        TextInput({ placeholder: '请输入菜单名', text: this.menuInput })
          .onChange((val: string) => { this.menuInput = val })
          .width(180)
          .borderRadius(12)
          .backgroundColor('#fffde4')
          .fontColor('#222')
        Button('添加')
          .margin({ left: 10 })
          .width(60)
          .height(36)
          .backgroundColor('linear-gradient(90deg, #ffb347 0%, #ffcc80 100%)')
          .borderRadius(12)
          .fontColor('#fff')
          .fontWeight(FontWeight.Bolder)
          .shadow({ radius: 4, color: '#ffd54f' })
          .onClick(() => { this.addMenu() })
      }
      .margin({ left: 24, right: 24, bottom: 24 })
      .align(Alignment.Center)

      // 菜单卡片区
      Scroll() {
        Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
          ForEach(this.menuList, (item: MenuItem, idx: number) => {
            Stack() {
              // 卡片内容
              Row() {
                Blank()
                Text(item.text)
                  .fontSize(18)
                  .fontColor('#222')
                  .textAlign(TextAlign.Center)
                  .width('100%')
                  .onClick(() => { this.changeCardColor(idx) })
                Blank()
              }
              .height('100%')
              .align(Alignment.Center)
              // 右上角删除按钮（绝对定位）
              Button('h', { type: ButtonType.Circle })
                .width(24)
                .height(24)
                .fontSize(18)
                .fontColor('#ff000000')
                .backgroundColor('#ff4d4f')
                .borderRadius(12)
                .position({ x: 99, y: -10 })
                .shadow({ radius: 4, color: '#ffb3b3' })
                .onClick(() => { this.deleteMenu(idx) })
            }
            .backgroundColor(COLOR_LIST[item.colorIdx])
            .borderRadius(16)
            .margin({ right: 12, bottom: 16 })
            .shadow({ radius: 6, color: '#e0e0e0' })
            .width(120)
            .height(48)
            .align(Alignment.Center)
          })
        }
      }
      .height(260)
      .margin({ left: 0, right: 0, bottom: 32 })
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .backgroundColor('rgba(255, 255, 255, 0)')
    .backdropBlur(10)
    .backgroundImagePosition(Alignment.Center)
    .backgroundImageSize(ImageSize.Cover)
  }
} 