# 第 7 章　约束最优化的理论和方法

*最优化方法 · 第 7 章课件转录 · 原 PDF 共 25 页*

**目录**

- [7.1 约束最优化问题与最优性条件](#sec-1)　2–14 页
- [7.2 约束优化的对偶理论](#sec-2)　15–25 页

<a id="sec-1"></a>

## 7.1 约束最优化问题与最优性条件（第 2–3 页）

**约束最优化问题**

$$
\begin{aligned}\min_x\quad &f(x)\\
\text{s.t.}\quad &c_i(x)=0,\quad i\in E,\\
&c_i(x)\ge0,\quad i\in I.\end{aligned}
$$

**可行域**

$$
X=\{x\mid c_i(x)=0,\ i\in E\,;\ c_i(x)\ge0,\ i\in I\}.
$$

求解约束优化问题，就是在可行域 $X$ 上寻求一个可行解 $x^*$，使得目标函数最小。

- $\bar{x}$ 处的**有效约束**指使 $c_i(\bar{x})=0$ 的约束条件。
- $\bar{x}$ 的**有效指标集**为 $\mathcal A(\bar{x})=E\cup I(\bar{x})$，其中 $I(\bar{x})=\{i\in I\mid c_i(\bar{x})=0\}$。

### 最小点与光滑性前提（第 4 页）

- 全局最小点和严格全局最小点的概念见定义 7.1.1。
- 局部最小点和严格局部最小点的概念见定义 7.1.2。

我们讨论的均为**局部最小点**，即存在 $\delta>0$，对 $\forall x\in\mathcal N(x^*,\delta)\cap X$，有 $f(x^*)\le f(x)$。

**最优性条件**　利用 $x^*$ 处目标函数和约束函数的信息，得到局部最小点的必要条件，即 KKT 条件。

**光滑性前提**　目标函数和约束函数是连续可微的。

### 约束最优化问题与下降方向集（第 5 页）

$$
\begin{aligned}\min_x\quad &f(x)=x_1^2+x_2^2\\
\text{s.t.}\quad &(x_1-1)^2+(x_2-1)^2\le1.\end{aligned}
$$

![圆形可行域与坐标轴](figures/ch7/p05-18.png)

**下降方向集**

$$
D(\bar{x})=\{d\mid d^T\nabla f(\bar{x})<0\}.
$$

### 序列可行方向集（SFD）（第 6 页）

设 $\bar{x}\in X$，如果存在序列 $\{\delta_k\}$ 和 $\{d_k\}$ 满足

$$
x_k=\bar{x}+\delta_kd_k\in X,\quad\forall k,
$$

且

$$
\delta_k\to0^+,\qquad d_k=\frac{x_k-\bar{x}}{\| x_k-\bar{x}\|}\to d,
$$

则称 $d$ 为 $\bar{x}$ 处的序列可行方向，所有这样的方向的集合称为序列可行方向集 $\operatorname{SFD}(\bar{x})$。

**引理 7.1.7**　设 $x^*$ 是约束优化问题的局部最小点。如果 $f(x)$ 和 $c_i(x)$ 都在 $x^*$ 处可微，则有

$$
d^T\nabla f(x^*)\ge0,\qquad\forall d\in\operatorname{SFD}(x^*).
$$

### 可行方向集与线性化可行方向集（第 7 页）

**可行方向集**　设 $\bar{x}\in X$，如果存在非零向量 $d$ 和 $\delta>0$，使得

$$
x=\bar{x}+td\in X,\quad\forall t\in(0,\delta),
$$

则称 $d$ 为 $\bar{x}$ 处的可行方向，所有可行方向的集合称为可行方向集 $\operatorname{FD}(\bar{x})$。

**线性化可行方向集**　设 $\bar{x}\in X$，如果存在非零向量 $d$，使得

$$
\begin{cases} d^T\nabla c_i(\bar{x})=0,& i\in E,\\
d^T\nabla c_i(\bar{x})\ge0,&i\in I(\bar{x}),\end{cases}
$$

则称 $d$ 为 $\bar{x}$ 处的线性化可行方向，所有线性化可行方向的集合称为线性化可行方向集 $\operatorname{LFD}(\bar{x})$。

### 约束规范条件（CQ）（第 8 页）

$$
\operatorname{FD}(\bar{x})\subseteq\operatorname{SFD}(\bar{x})\subseteq\operatorname{LFD}(\bar{x}).
$$

1. **线性函数约束规范条件（LFCQ）**　所有有效约束 $c_i$，$i\in E\cup I(x^*)$，都是线性函数。
2. **线性无关约束规范条件（LICQ）**　所有有效约束的梯度 $\nabla c_i(x^*)$，$i\in E\cup I(x^*)$，都是线性无关的。

**结论**　如果上述约束规范之一成立，则有 $\operatorname{SFD}(\bar{x})=\operatorname{LFD}(\bar{x})$，在局部最小点处有

$$
D(\bar{x})\cap\operatorname{LFD}(\bar{x})=\varnothing.
$$

> **校注**　第 6 页将序列方向归一化。比较三个方向集时，需统一取单位方向，或将序列方向扩展到所有正倍数。

### 定理 7.1.10　KKT 定理（第 9 页）

设 $x^*$ 是约束优化问题的局部最小点，目标函数和约束条件在 $x^*$ 的邻域内一阶连续可微。如果满足合适的条件，则存在拉格朗日乘子 $\lambda_i$，$i=1,2,\ldots,m$，使得

$$
\begin{aligned}\nabla f(x^*)&=\sum_{i=1}^m\lambda_i\nabla c_i(x^*),\\
 c_i(x^*)&=0,&&i\in E,\\
c_i(x^*)&\ge0,&&i\in I,\\
\lambda_i&\ge0,&&i\in I,\\
\lambda_i c_i(x^*)&=0,&&i\in I.\end{aligned}
$$

### 例 7-1　判断 KKT 点（第 10 页）

考虑约束优化问题

$$
\begin{aligned}\min_x\quad &f(x)=x_1^2+x_2\\
\text{s.t.}\quad &x_1^2+x_2^2-9\le0,\\
&x_1+x_2-1\le0.\end{aligned}
$$

判断 $[0,-3]^T$ 是否为 KKT 点。

### 凸规划（第 11 页）

如果目标函数 $f(x)$ 是凸函数，可行域 $X$ 为凸集，则约束规划为凸规划。

**凸规划问题中，如果 $x^*$ 是 KKT 点，则 $x^*$ 为全局最优解。**

1. 目标函数是凸函数。
2. 不等式约束 $c_i(x)\ge0$（$i\in I$）中的 $c_i$ 是凹函数。
3. 等式约束 $c_i(x)=0$（$i\in E$）中的 $c_i$ 是线性函数。

### 例 7-2　求最优解（第 12 页）

考虑约束优化问题，求最优解。

$$
\begin{aligned}\min_x\quad &f(x)=(x_1-2)^2+(x_2-1)^2\\
\text{s.t.}\quad &-x_1^2+x_2\ge0,\\
&-x_1-x_2+2\ge0.\end{aligned}
$$

### 二阶充分条件（第 13 页）

设 $(x^*,\lambda^*)$ 是一个 KKT 点，如果

$$
d^T\nabla_{xx}^2 L(x^*,\lambda^*)d>0,\quad\forall d\in F_2(x^*)\setminus\{0\},
$$

则 $x^*$ 是一个严格局部最小点。其中 $L(x,\lambda^*)$ 是拉格朗日函数。

$$
L(x,\lambda^*)=f(x)-\sum_{i=1}^m\lambda_i^* c_i(x).
$$

$$
F_2(x^*)=\left\{d\ \middle|\ \begin{aligned}\nabla c_i(x^*)^Td&=0,&&i\in E,\\
\nabla c_i(x^*)^Td&=0,&&i\in I^+(x^*),\\
\nabla c_i(x^*)^Td&\ge0,&&i\in I^0(x^*)\end{aligned}\right\}.
$$

> **校注**　原页写作 $\nabla_{xx}L$，方向条件中使用 $x$。这里明确为 $x^*$ 处的二阶导数，排除零方向。$I^+$、$I^0$ 分别对应正乘子和零乘子的有效不等式约束。

### 例 7-3　判断严格局部最优解（第 14 页）

用约束优化问题的一阶必要条件和二阶充分条件判断

$$
x^1=\begin{bmatrix}2\\
-3\end{bmatrix},\quad x^2=\begin{bmatrix}4\\
-3\end{bmatrix},\quad x^3=\begin{bmatrix}3+\sqrt{10}\\
0\end{bmatrix},\quad x^4=\begin{bmatrix}3-\sqrt{10}\\
0\end{bmatrix}
$$

是不是下列约束优化问题的严格局部最优解。

$$
\begin{aligned}\min_x\quad &f(x)=x_1\\
\text{s.t.}\quad &3(x_1-3)^2+x_2\ge0,\\
&(x_1-3)^2+x_2^2-10=0.\end{aligned}
$$

<a id="sec-2"></a>

## 7.2 约束优化的对偶理论（第 15–16 页）

**原问题（primal problem）**

$$
\begin{aligned} v(P)=\min_x\quad &f(x)\\
\text{s.t.}\quad &g_i(x)\ge0,\quad i=1,2,\ldots,m,\\
&h_i(x)=0,\quad i=1,2,\ldots,\ell,\\
&x\in\mathbb{R}^n.\end{aligned}
$$

**Lagrange 对偶问题（dual problem）**

$$
v(D)=\max_{\lambda\ge0,\,\mu } d(\lambda,\mu).
$$

### 拉格朗日函数与拉格朗日对偶函数（第 17 页）

**拉格朗日函数**

$$
L(x,\lambda,\mu)=f(x)-\sum_{i=1}^m\lambda_i g_i(x)-\sum_{i=1}^{\ell}\mu_i h_i(x).
$$

**拉格朗日对偶函数**

$$
d(\lambda,\mu)=\min_x\left\{f(x)-\sum_{i=1}^m\lambda_i g_i(x)-\sum_{i=1}^{\ell}\mu_i h_i(x)\right\}.
$$

1. 对 $\lambda\ge0$，有 $d(\lambda,\mu)\le v(P)$，即 $d(\lambda,\mu)$ 为原问题的最优值提供了下界。
2. $d(\lambda,\mu)$ 为凹函数。

### 对偶问题与极值顺序（第 18 页）

取不同的拉格朗日乘子，使所得下界最靠近原问题的最优值。

$$
\max_{\lambda,\mu }\ d(\lambda,\mu),\qquad\text{s.t.}\quad\lambda\ge0.
$$

对偶问题是对拉格朗日函数先对 $x$ 求最小，再对乘子求最大。

$$
v(D)=\max_{\lambda\ge0,\,\mu }\min_x\left\{f(x)-\sum_{i=1}^m\lambda_i g_i(x)-\sum_{i=1}^{\ell}\mu_i h_i(x)\right\}.
$$

**交换顺序？**

$$
v(P)=\min_x\max_{\lambda\ge0,\,\mu }\left\{f(x)-\sum_{i=1}^m\lambda_i g_i(x)-\sum_{i=1}^{\ell}\mu_i h_i(x)\right\}.
$$

> **校注**　原页极大化下标只列出 $\lambda\ge0$，等式乘子 $\mu$ 自由取值。极值未必能取到时，分别用 $\inf$ 和 $\sup$ 表示。

### 例 7-4　写出线性规划的对偶问题（第 19 页）

$$
\begin{aligned} v(P)&=\min_x c^T x & v(D)&=\max_y b^T y\\
\text{s.t.}\quad &Ax=b &\text{s.t.}\quad &A^T y\le c,\\
&x\ge0.\end{aligned}
$$

### 例 7-5　写出约束规划的对偶问题（第 20 页）

$$
\begin{aligned}\min_x\quad &f(x)=x_1^2+x_2^2\\
\text{s.t.}\quad &g_1(x)=x_1-x_2-2\ge0,\\
&g_2(x)=-\frac{1}{2} x_1-x_2-1\ge0.\end{aligned}
$$

### 对偶问题的几何解释（第 21 页）

![原课件手绘图，上图标出原问题与对偶问题的最优值之差，下图两者相等](figures/ch7/p21-93.png)

### 弱对偶定理（第 22 页）

如果 $v(P)$ 是原问题的最优值，$v(D)$ 是对偶问题的最优值，则有

$$
v(D)\le v(P).
$$

如果 $\bar{x}$ 是原问题的可行解，$(\bar\lambda,\bar\mu)$ 是对偶问题的可行解，则有

$$
d(\bar\lambda,\bar\mu)\le f(\bar{x}).
$$

**推论 1**

- 如果 $v(D)=+\infty$，则原问题无可行解。
- 如果 $v(P)=-\infty$，则对偶问题无可行解。

**推论 2**　如果 $\bar{x}$ 和 $(\bar\lambda,\bar\mu)$ 分别是原问题和对偶问题的可行解，且 $f(\bar{x})=d(\bar\lambda,\bar\mu)$，则 $\bar{x}$ 和 $(\bar\lambda,\bar\mu)$ 分别是原问题和对偶问题的最优解。

### 强对偶定理（第 23 页）

$v(P)=v(D)$ 的充分条件如下。

1. $f(x)$ 是凸函数，$h_i(x)$ 为线性函数，$g_i(x)$ 为凹函数。
2. 存在 $\hat x\in\operatorname{relint}D$，使得 $g_i(\hat x)>0$（所有不等式约束），$h_i(\hat x)=0$（所有等式约束）。

**凸规划满足 Slater 条件时，强对偶成立。**

### KKT 点和鞍点（第 24 页）

对于凸规划，如果 $x^*$ 是 KKT 点，则其对应的乘子 $(\lambda^*,\mu^*)$ 是对偶问题的最优解，即

$$
f(x^*)=v(P),\quad d(\lambda^*,\mu^*)=v(D),\quad v(P)=v(D).
$$

在 KKT 点，

$$
L(x^*,\lambda,\mu)\le L(x^*,\lambda^*,\mu^*)\le L(x,\lambda^*,\mu^*).
$$

称 $(x^*,\lambda^*,\mu^*)$ 为拉格朗日函数的**鞍点**。

对于凸规划，如果 $(x^*,\lambda^*,\mu^*)$ 是拉格朗日函数的鞍点，则 $x^*$ 是原问题的 KKT 点。

### 鞍点定理（第 25 页）

如果强对偶成立，$v(P)=v(D)$，且 $f(x^*)=v(P)$，$d(\lambda^*,\mu^*)=v(D)$，则

$$
L(x^*,\lambda,\mu)\le L(x^*,\lambda^*,\mu^*)\le L(x,\lambda^*,\mu^*),
$$

$(x^*,\lambda^*,\mu^*)$ 为拉格朗日函数的鞍点。

反之，如果 $(x^*,\lambda^*,\mu^*)$ 为拉格朗日函数的鞍点，则强对偶成立，且 $f(x^*)=v(P)$，$d(\lambda^*,\mu^*)=v(D)$。
