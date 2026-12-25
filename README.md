# 面向上海地铁短区间突发中断的双层发车频率优化

本项目为上海大学《最优化方法》综合性课程研究项目，围绕上海地铁 2 号线“人民广场—南京东路”早高峰短区间双向中断场景，构建了一套融合**频率凸重构（第 1 章）、非线性最小二乘光滑标定（第 5 章）、线搜索与信赖域/拟牛顿法（第 3、4 章）、拉格朗日对偶分解与 KKT 认证（第 7 章）以及 Fisk 随机用户均衡（SUE）与分层投影 BFGS 双层精修**的全网 18 线应急调度优化框架。

## 核心目录结构（已精简）

- `runCourseOptimizationSuite.m`：主线实验一键复现入口（实验 1–5：光滑标定、七类求解器基准、全量 84-OD 双层对比、Fisk SUE 与 1.35× 客流激增压力测试、影子价格与 Pareto 前沿）。
- `course_opt/`：课程核心最优化算法模块与扩展实验：
  - `fitSmoothCongestionCh5.m`：阻尼 Gauss–Newton 与 Levenberg–Marquardt 光滑拥堵标定
  - `buildConvexSubproblem.m` / `projectOntoResourcePolytope.m`：频率空间凸重构与闭式注水欧氏投影
  - `lineSearchCh3.m` / `solveLagrangianDualKKT.m` / `solveCourseBenchmarkCh4.m`：一维/非精确线搜索、拉格朗日对偶分解、ALM + SD / FR-CG / BFGS / Dog-leg 基准
  - `prepareFastNet.m` / `assignPassengersFast.m` / `assignPassengersSUE.m` / `optimizeBiLevelCourse.m`：无损加速全量 84-OD 评价器、Fisk MSA 均衡与分层子空间投影 BFGS 双层精修
  - `runSensitivityAndRobustness.m`：全量 84-OD 多维参数灵敏度（$\eta, h_{\min}, \theta$）与 30 组蒙特卡洛客流波动鲁棒性检验
  - `plot_paper_extra_figures.py`：生成 300 DPI 出版级上海地铁实景效果对比图、灵敏度图与鲁棒性图
- `report/`：LaTeX 课程论文源码与终版 PDF（[report/main.pdf](report/main.pdf)，双击 `report/build.cmd` 可一键重编译）。
- `docs/`：零外部依赖的上海地铁 18 线交互式应急调度与 Ch.7 对偶实时演示前端（直接浏览器打开 `docs/index.html` 即可演示）。
- `legacy_archive/`：历史早期离散穷举原型与未进入主线的支线扩展脚本归档（不干扰主线复现）。

## 快速复现

在 MATLAB 中执行主线与灵敏度/鲁棒性全套实验：

```matlab
runCourseOptimizationSuite
run('course_opt/runSensitivityAndRobustness.m')
```

在命令行重新生成论文出版级地图、灵敏度与鲁棒性插图：

```bash
python course_opt/plot_paper_extra_figures.py
```
