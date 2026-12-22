# 上海地铁短区间故障下的发车间隔优化

本项目是一个 MATLAB 运筹与优化课程实验。当前论文主线为：

```text
短区间故障 -> 换乘拥堵上升 -> 在资源约束下优化发车间隔 -> 系统损失和换乘超载下降
```

默认 `main.m` 只运行主线实验和主线敏感性分析。公交接驳、车站关闭、鲁棒性等扩展分析保留在代码中，但默认跳过；如需运行，可在 `main.m` 中设置：

```matlab
params.runExtendedAnalyses = true;
```

## 运行方式

在 MATLAB 中打开本目录，执行：

```matlab
main
```

输出目录：

- `output/mainline/`：正文主线图，推荐放进报告。
- `output/extensions/`：扩展实验图，默认不重新生成全部扩展分析。
- `output/diagnostics/`：连通性诊断和辅助图。

## 当前主线模型

决策变量是受影响线路的发车间隔 `h_l`。当前主线优化线路为 2、8、10 号线。

候选发车间隔：

```text
h_l = 1.5, 2.0, 2.5, ..., h_l^0
```

其中 `h_l^0` 是正常发车间隔，步长为 `0.5 min`。

调度成本不再使用“发车间隔差值”，而是使用额外发车频率：

```text
f_l = 60 / h_l
extraTrips_l = max(0, f_l - f_l^0)
dispatchCost = eta * sum(extraTrips_l)
```

默认约束：

```text
minSafeHeadway = 1.5 min
maxExtraTripsPerHour = 20
eta = 50
```

也就是：最小安全发车间隔不低于 1.5 分钟，总加开班次不超过 20 班/小时。

## 当前主线结果

短区间故障未优化：

```text
systemAvgLoss = 2.39
transferExcess = 2179
```

发车间隔优化后：

```text
systemAvgLoss = 1.84
transferExcess = 408
totalExtraTrips = 19.52 trains/hour
dispatchCost = 976.2
```

优化方案：

```text
2号线：3.5 min -> 2.0 min
8号线：4.5 min -> 4.5 min
10号线：4.5 min -> 3.0 min
```

解释：在 20 班/小时的应急资源上限下，模型没有把所有线路都压到最小间隔，而是优先加密 2 号线和 10 号线。

## 推荐正文图表

- `mainline_01_fault_impact.png`：正常 vs 故障，说明故障造成系统损失和换乘超载上升。
- `mainline_02_optimization_effect.png`：故障未优化 vs 发车优化，展示优化效果。
- `mainline_03_headway_changes.png`：最优发车间隔和额外发车次数。
- `mainline_04_transfer_relief.png`：关键换乘站客流和超载缓解。
- `mainline_05_candidate_objectives.png`：候选方案目标函数。
- `mainline_06_pareto_tradeoff.png`：额外班次与系统损失的权衡。
- `mainline_07_feedback_effect.png`：拥堵反馈机制影响。
- `mainline_09_eta_sensitivity.png`：调度成本权重敏感性。
- `mainline_10_resource_budget_sensitivity.png`：应急资源上限敏感性。
- `mainline_11_min_headway_sensitivity.png`：最小安全发车间隔敏感性。

## 主线敏感性结论

- 当 `eta = 20, 50, 100` 时，最优方案仍倾向于使用接近 20 班/小时的加开资源，系统损失约为 `1.75`。
- 当 `eta = 200` 时，模型明显更保守，额外发车降至约 `6.86` 班/小时，系统损失上升到约 `2.33`。
- 当资源上限从 `10` 提高到 `25` 班/小时时，系统损失整体下降。
- 最小安全间隔从 `2.5` 放宽到 `1.5` 后，可行空间扩大，但资源上限仍会限制最终加密程度。

## 最优性说明


```text
本文在 0.5 分钟离散精度、最小安全发车间隔和总加开班次资源约束下，
对候选发车方案进行完全枚举，因此所得方案是该候选集合内的最优解。
```

完整地铁调度若加入真实运行图、车辆周转、司机排班和离散路径选择，会成为更复杂的大规模优化问题。

## 展示前端
可参考"\TruePrj\Metro"但是要自行适配本项目剔除无用的东西，并改善性能。