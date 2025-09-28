# 吃了吗 (EAT) 🍽️

[![HarmonyOS](https://img.shields.io/badge/HarmonyOS-5.0.1-blue.svg)](https://developer.harmonyos.com/)
[![Version](https://img.shields.io/badge/version-1.0.1-green.svg)](https://github.com/chendi126/harmonyOS-Eat)
[![License](https://img.shields.io/badge/license-MIT-orange.svg)](LICENSE)

> 全面的个人饮食记录与分析平台 - 不只记录美食，更懂您的味蕾！

## 📱 应用简介

吃了吗不仅仅是一个记录食物的应用，它是您的个人饮食顾问、社交分享平台和营养指导专家。我们致力于为用户提供一个全方位、个性化的饮食管理解决方案。

## ✨ 核心功能

### 🔍 个人饮食洞察
- **AI食物分析**: 基于AI的食物分析，了解您的饮食偏好和模式
- **健康评分系统**: 个性化健康评分，量化您的饮食多样性
- **消费趋势追踪**: 智能管理您的饮食支出
- **标签分布可视化**: 直观了解您的饮食分类

### 🌟 美食社交分享
- **精美模板分享**: 分享您的美食体验
- **评分标签系统**: 支持食物评分和标签系统
- **个性化故事**: 个性化美食故事创作
- **社区连接**: 连接美食爱好者社区

### 🥗 专业营养分析
- **营养成分查询**: 详细的食物营养成分查询
- **卡路里目标**: 个性化的每日卡路里目标设定
- **营养均衡建议**: 智能营养均衡建议
- **实时监控**: 实时营养摄入监控

### 🎯 实用工具
- **随机菜单**: 随机菜单选取，解决选择困难
- **美食时间轴**: 美食回忆时间轴
- **个性化推荐**: 个性化菜单推荐
- **饮食日历**: 饮食日历查看
- **预算管理**: 智能预算管理功能

## 🏆 产品亮点

- ✅ **隐私保护**: 注重私密性，所有数据都存储在本地
- ✅ **精美设计**: 精美UI设计，操作简单直观
- ✅ **个性化分析**: 个性化分析与建议，而非简单记录
- ✅ **持续更新**: 不断增加新功能

## 🛠️ 技术栈

- **开发平台**: HarmonyOS 5.0.1
- **开发语言**: ArkTS
- **UI框架**: ArkUI
- **构建工具**: Hvigor
- **数据存储**: 本地数据存储 (DataPreferences)
- **权限**: 网络访问、通知提醒

## 📦 项目结构

```
harmonyOS-Eat/
├── AppScope/                 # 应用全局配置
│   ├── app.json5            # 应用配置文件
│   └── resources/           # 全局资源文件
├── entry/                   # 主模块
│   ├── src/main/
│   │   ├── ets/            # ArkTS源码
│   │   │   ├── components/ # 自定义组件
│   │   │   ├── pages/      # 页面文件
│   │   │   ├── utils/      # 工具类
│   │   │   └── entryability/ # 入口能力
│   │   └── resources/      # 资源文件
│   ├── build-profile.json5 # 模块构建配置
│   └── oh-package.json5    # 模块依赖配置
├── build-profile.json5      # 项目构建配置
├── hvigorfile.ts           # 构建脚本
└── oh-package.json5        # 项目依赖配置
```

## 🚀 快速开始

### 环境要求

- HarmonyOS SDK 5.0.1 或更高版本
- DevEco Studio 5.0 或更高版本
- Node.js 16.0 或更高版本

### 安装步骤

1. **克隆项目**
   ```bash
   git clone https://github.com/chendi126/harmonyOS-Eat.git
   cd harmonyOS-Eat
   ```

2. **安装依赖**
   ```bash
   npm install
   ```

3. **配置签名**
   - 在 `build-profile.json5` 中配置您的签名信息
   - 确保证书和Profile文件路径正确

4. **运行项目**
   - 使用 DevEco Studio 打开项目
   - 连接HarmonyOS设备或启动模拟器
   - 点击运行按钮

## 📱 主要页面

- **首页**: 欢迎界面和快速操作
- **记账页**: 食物记录和价格记录
- **功能页**: 各种实用功能入口
- **统计页**: 数据分析和可视化展示
- **美食体验中心**: 个人洞察、社交分享、营养分析

## 🔧 开发指南

### 添加新功能

1. 在 `entry/src/main/ets/pages/` 中创建新页面
2. 在 `entry/src/main/resources/base/profile/main_pages.json` 中注册页面
3. 在相应的导航页面中添加入口

### 自定义组件

组件位于 `entry/src/main/ets/components/` 目录下，遵循ArkUI组件开发规范。

### 数据存储

使用 `@ohos.data.preferences` 进行本地数据存储，确保用户隐私安全。

## 🤝 贡献指南

我们欢迎所有形式的贡献！请遵循以下步骤：

1. Fork 本仓库
2. 创建您的特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交您的更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 打开一个 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 📞 联系我们

- 项目链接: [https://github.com/chendi126/harmonyOS-Eat](https://github.com/chendi126/harmonyOS-Eat)
- 问题反馈: [Issues](https://github.com/chendi126/harmonyOS-Eat/issues)

## 🙏 致谢

感谢所有为这个项目做出贡献的开发者和用户！

---

**吃了吗** - 让每一餐都有意义 ❤️
