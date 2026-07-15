# Master Research Archive

本项目用于完成基于偏振成像与神经网络颜色空间转换的硕士课题研究。

## 项目目标

构建多光源条件下 RGB→XYZ 映射模型，实现颜色空间转换与色差优化。

## 项目结构

- backup/：历史版本与备份文件
- data/：原始数据与处理中间结果
- docs/：项目文档与实验记录
- figures/：论文插图与结果图像
- functions/：通用函数库
- results/：数据集、模型与评估结果
- src/：主程序源码
- third_party/：第三方工具箱与外部依赖

## 数据流程

原始反射率数据库
→ 光谱插值与去重
→ 数据集生成
→ 神经网络训练
→ XYZ预测
→ 色差评价

## 环境要求

- MATLAB R2024a 或以上版本
- Deep Learning Toolbox
- Statistics and Machine Learning Toolbox
- Parallel Computing Toolbox（可选）