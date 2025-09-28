/**
 * 颜色和样式工具类
 * 提供全局一致的颜色常量和UI样式，便于统一和维护应用的UI主题
 */

// 定义阴影属性接口
interface ShadowOptions {
  radius: number;
  color: string;
  offsetX: number;
  offsetY: number;
}

// 定义渐变属性接口
interface GradientOptions {
  angle: number;
  colors: Array<[string, number]>;
}

// 定义按钮样式接口
interface ButtonStyle {
  backgroundColor: string;
  fontColor: string;
  borderRadius: number;
  shadow: ShadowOptions | null;
}

// 定义卡片样式接口
interface CardStyle {
  backgroundColor: string;
  borderRadius: number;
  shadow: ShadowOptions;
  padding: number;
}

export class ColorUtils {
  // 主题色系
  static readonly PRIMARY: string = '#FF7043'; // 主色调（橙色）
  static readonly PRIMARY_DARK: string = '#E64A19'; // 深色主色调
  static readonly PRIMARY_LIGHT: string = '#FFCCBC'; // 浅色主色调
  static readonly ACCENT_COLOR: string = '#FF7043'; // 强调色（兼容旧代码）
  static readonly SECONDARY: string = '#03A9F4'; // 次要色调（蓝色）
  
  // 文本颜色
  static readonly TEXT_PRIMARY: string = '#333333'; // 主要文本
  static readonly TEXT_SECONDARY: string = '#666666'; // 次要文本
  static readonly TEXT_HINT: string = '#999999'; // 提示文本
  static readonly TEXT_LIGHT: string = '#FFFFFF'; // 亮色文本（用于深色背景）
  
  // 状态颜色
  static readonly SUCCESS: string = '#4CAF50'; // 成功状态（绿色）
  static readonly WARNING: string = '#FFC107'; // 警告状态（黄色）
  static readonly ERROR: string = '#FF5252'; // 错误状态（红色）
  static readonly INFO: string = '#2196F3'; // 信息状态（蓝色）
  
  // 背景颜色
  static readonly BG_PAGE: string = '#F5F5F5'; // 页面背景
  static readonly BG_CARD: string = '#FFFFFF'; // 卡片背景
  static readonly BG_HIGHLIGHT: string = 'rgba(255, 112, 67, 0.1)'; // 高亮背景
  static readonly BG_GRADIENT_START: string = '#FFF8E1'; // 渐变背景起始色
  static readonly BG_GRADIENT_END: string = '#FFD8A0'; // 渐变背景结束色
  
  // 边框和分割线
  static readonly DIVIDER: string = 'rgba(0, 0, 0, 0.1)'; // 分割线
  static readonly BORDER: string = '#EEEEEE'; // 边框
  
  // 阴影
  static readonly SHADOW: string = 'rgba(0, 0, 0, 0.1)'; // 阴影颜色
  
  // 预算和统计图表颜色
  static readonly BUDGET_LOW: string = '#4CAF50'; // 预算使用率低
  static readonly BUDGET_MEDIUM: string = '#FFC107'; // 预算使用率中
  static readonly BUDGET_HIGH: string = '#FF5252'; // 预算使用率高
  
  // 营养素颜色
  static readonly CARBS_COLOR: string = '#4CAF50'; // 碳水化合物
  static readonly PROTEIN_COLOR: string = '#2196F3'; // 蛋白质
  static readonly FAT_COLOR: string = '#FF9800'; // 脂肪
  static readonly FIBER_COLOR: string = '#9C27B0'; // 纤维
  
  // UI样式常量
  static readonly BORDER_RADIUS_SM: number = 8; // 小圆角
  static readonly BORDER_RADIUS_MD: number = 16; // 中圆角
  static readonly BORDER_RADIUS_LG: number = 24; // 大圆角
  
  static readonly PADDING_XS: number = 4; // 极小内边距
  static readonly PADDING_SM: number = 8; // 小内边距
  static readonly PADDING_MD: number = 16; // 中内边距
  static readonly PADDING_LG: number = 24; // 大内边距
  
  static readonly MARGIN_XS: number = 4; // 极小外边距
  static readonly MARGIN_SM: number = 8; // 小外边距
  static readonly MARGIN_MD: number = 16; // 中外边距
  static readonly MARGIN_LG: number = 24; // 大外边距
  
  static readonly FONT_SIZE_XS: number = 12; // 极小字体
  static readonly FONT_SIZE_SM: number = 14; // 小字体
  static readonly FONT_SIZE_MD: number = 16; // 中字体
  static readonly FONT_SIZE_LG: number = 20; // 大字体
  static readonly FONT_SIZE_XL: number = 24; // 特大字体
  static readonly FONT_SIZE_XXL: number = 32; // 超大字体
  
  // 卡片阴影样式
  static readonly CARD_SHADOW: ShadowOptions = {
    radius: 12,
    color: 'rgba(0, 0, 0, 0.1)',
    offsetX: 0,
    offsetY: 4
  };
  
  // 按钮阴影样式
  static readonly BUTTON_SHADOW: ShadowOptions = {
    radius: 8,
    color: 'rgba(0, 0, 0, 0.2)',
    offsetX: 0,
    offsetY: 2
  };
  
  // 页面背景渐变
  static readonly PAGE_GRADIENT: GradientOptions = {
    angle: 135,
    colors: [
      ['#FFFFFF', 0.0],
      ['#F8F9FA', 0.3],
      ['#F0F4F8', 0.6],
      ['#E8F0F8', 1.0]
    ]
  };
  
  // 预算卡片渐变
  static readonly BUDGET_CARD_GRADIENT: GradientOptions = {
    angle: 45,
    colors: [
      ['#FF9E80', 0.0],
      ['#FF7043', 0.5],
      ['#FF5722', 1.0]
    ]
  };
  
  // 返回带透明度的颜色
  static withOpacity(color: string, opacity: number): string {
    // 简单处理十六进制颜色，实际应用中可能需要更复杂的颜色处理
    if (color.startsWith('#')) {
      if (color.length === 7) { // #RRGGBB 格式
        return color + Math.round(opacity * 255).toString(16).padStart(2, '0');
      }
    } else if (color.startsWith('rgb')) {
      // 已经是rgba格式，替换透明度
      if (color.startsWith('rgba')) {
        return color.replace(/[\d\.]+\)$/, `${opacity})`);
      }
      // 将rgb转为rgba
      return color.replace(')', `, ${opacity})`).replace('rgb', 'rgba');
    }
    return color;
  }
  
  // 获取预算百分比对应的颜色
  static getBudgetColor(percentage: number): string {
    if (percentage < 70) return ColorUtils.BUDGET_LOW;
    if (percentage < 90) return ColorUtils.BUDGET_MEDIUM;
    return ColorUtils.BUDGET_HIGH;
  }
  
  // 获取标准按钮样式
  static getPrimaryButtonStyle(): ButtonStyle {
    return {
      backgroundColor: ColorUtils.PRIMARY,
      fontColor: '#FFFFFF',
      borderRadius: ColorUtils.BORDER_RADIUS_MD,
      shadow: ColorUtils.BUTTON_SHADOW
    };
  }
  
  // 获取次要按钮样式
  static getSecondaryButtonStyle(): ButtonStyle {
    return {
      backgroundColor: '#F0F0F0',
      fontColor: ColorUtils.TEXT_SECONDARY,
      borderRadius: ColorUtils.BORDER_RADIUS_MD,
      shadow: null
    };
  }
  
  // 获取卡片样式
  static getCardStyle(): CardStyle {
    return {
      backgroundColor: ColorUtils.BG_CARD,
      borderRadius: ColorUtils.BORDER_RADIUS_MD,
      shadow: ColorUtils.CARD_SHADOW,
      padding: ColorUtils.PADDING_MD
    };
  }
} 