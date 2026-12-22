# 第 5 章　最小二乘问题

*最优化方法 · 第 5 章课件转录 · 原 PDF 共 20 页*

**目录**

- [5.1 最小二乘问题概述](#sec-1)　2–3 页
- [5.2 线性最小二乘问题](#sec-2)　4–7 页
- [5.3 非线性最小二乘问题的 Gauss–Newton 法](#sec-3)　8–11 页
- [5.4 非线性最小二乘问题的 Levenberg–Marquardt 法](#sec-4)　12–17 页
- [最小二乘问题数值作业](#sec-5)　18–20 页

<a id="sec-1"></a>

## 5.1 最小二乘问题概述（第 2–3 页）

**统计学问题**　观测到一组数据 $(t_1,y_1),(t_2,y_2),\ldots,(t_m,y_m)$，采用某种函数 $y=\tilde f(x,t)$ 拟合数据，使得剩余量的平方和最小。

$$
\min_x\sum_{i=1}^m r_i^2(x),\qquad r_i(x)=\tilde f(x,t_i)-y_i.
$$

将残量平方和作为目标函数的最小化问题，称为**最小二乘（Least-Square）问题**。

- **线性最小二乘问题**中，$r_i(x)$ 是 $x$ 的线性函数。
- **非线性最小二乘问题**中，$r_i(x)$ 是 $x$ 的非线性函数。

**例 5.2.1　线性拟合**

假设观测数据如下，求其线性拟合系数。

| $i$ | $t_i$ | $y_i$ |
|---:|---:|---:|
| 1 | −1 | −2 |
| 2 | 1 | −1 |
| 3 | 1 | 1 |
| 4 | 2 | 3 |

![四个观测点的散点图](figures/ch5/p03-12.png)

<a id="sec-2"></a>

## 5.2 线性最小二乘问题（第 4–5 页）

线性最小二乘问题的残量为 $r_i(x)=a_i^Tx-b_i$。

$$
\min_x f(x)=\sum_{i=1}^m\frac{1}{2} r_i^2=\frac{1}{2}\| r\|^2=\frac{1}{2}\| Ax-b\|^2.
$$

其中 $A\in\mathbb R^{m\times n}$ 是系数矩阵，$x\in\mathbb{R}^n$，$b\in\mathbb{R}^m$。

$$
\min_x f(x)=\frac{1}{2}\| Ax-b\|^2=\frac{1}{2} x^TA^TAx-b^TAx+\frac{1}{2} b^Tb.
$$

这是一个凸优化问题，任何局部最优解即为全局最优解。最优解的充要条件为

$$
\nabla f(x^*)=A^T A x^*-A^T b=0,\qquad A^T A x^*=A^T b.
$$

**课件注**

1. 当 $m\le n$ 时，$x^*$ 能使 $\| Ax-b\|=0$，否则 $x^*$ 只是最优解，记为 $x_{LS}$。
2. 后面的讨论中，假设 $m\ge n$。

> **校注**　第 1 条还需要方程组相容。若 $A$ 满行秩，则对任意 $b$ 都有精确解。$m>n$ 时也可能有精确解。

### （一）满秩线性最小二乘问题（第 6 页）

如果 $A\in\mathbb{R}^{m\times n}$ 是列满秩矩阵，则 $A^TA$ 是对称正定矩阵。可以采用 Cholesky 分解法求解方程

$$
A^TAx=A^Tb.
$$

由于 $\operatorname{cond}_2(A^TA)=\operatorname{cond}_2(A)^2$，更好的方法是采用 QR 分解。

$$
A=QR,\qquad Q\in\mathbb{R}^{m\times m},\qquad R=\begin{bmatrix}\hat R\\
0\end{bmatrix}\in\mathbb{R}^{m\times n}.
$$

最小化 $\| Ax-b\|^2$ 等价于最小化 $\|\hat R x-c_1\|^2$。

> **校注**　原页的条件数等式右侧印作 $\operatorname{cond}(A)$，上式已补平方。$c_1$ 为 $Q^Tb$ 的前 $n$ 个分量。

### （二）不满秩线性最小二乘问题（第 7 页）

当 $\operatorname{rank}(A)=r<n$ 时，可以证明问题的极小范数解为 $x_{LS}=A^\dagger b$，其中 $A^\dagger$ 为 $A$ 的广义逆矩阵。

$$
A=U\begin{bmatrix}\Sigma_r&0\\
0&0\end{bmatrix} V^T,\qquad A^\dagger=V\begin{bmatrix}\Sigma_r^{-1}&0\\
0&0\end{bmatrix} U^T.
$$

$$
x_{LS}=\sum_{i=1}^r\frac{u_i^Tb}{\sigma_i}v_i.
$$

**例**　用 SVD 分解求解超定方程组 $Ax=b$。

$$
A=\begin{bmatrix}1&2&3&4\\
1&4&5&6\\
1&5&6&7\\
1&8&9&10\\
1&11&12&13\end{bmatrix},\qquad b=\begin{bmatrix}11\\
13\\
15\\
18\\
20\end{bmatrix}.
$$

课件给出的 $[U,D,V]=\operatorname{svd}(A)$ 的结果为

$$
D\approx\begin{bmatrix}29.9582&0&0&0\\
0&1.5833&0&0\\
0&0&0&0\\
0&0&0&0\\
0&0&0&0\end{bmatrix}.
$$

<a id="sec-3"></a>

## 5.3 非线性最小二乘问题的 Gauss–Newton 法（第 8–9 页）

对于非线性最小二乘问题，仍然可以用二次型函数来近似。

$$
\min_d q_k(d)=f(x^{(k)})+\nabla f(x^{(k)})^Td+\frac{1}{2} d^T\nabla^2 f(x^{(k)})d.
$$

$$
\begin{aligned} f(x^{(k)})&=\frac{1}{2}\sum_{i=1}^m r_i^2(x^{(k)})=\frac{1}{2}\| r(x^{(k)})\|^2,\\
\nabla f(x^{(k)})&=\sum_{i=1}^m r_i(x^{(k)})\nabla r_i(x^{(k)})=J^T(x^{(k)})r(x^{(k)}),\\
\nabla^2 f(x^{(k)})&=J^T(x^{(k)})J(x^{(k)})+\sum_{i=1}^m r_i(x^{(k)})\nabla^2 r_i(x^{(k)})\\
&=M(x^{(k)})+S(x^{(k)}).\end{aligned}
$$

$$
x^{(k+1)}=x^{(k)}-\bigl(M(x^{(k)})+S(x^{(k)})\bigr)^{-1}J_k^T r_k.
$$

> **校注**　原页求和式前漏印 $1/2$。这里按同页范数式、梯度和 Hessian 统一。$J_k=J(x^{(k)})$，$r_k=r(x^{(k)})$。

### 小残量假设与算法 5.3.1（第 10 页）

在 $x^*$ 附近，残量 $r_i(x^*)\approx0$，因此

$$
\nabla^2 f(x^*)\approx J^T(x^*)J(x^*).
$$

$$
x^{(k+1)}=x^{(k)}-(J_k^TJ_k)^{-1}J_k^Tr_k.
$$

**算法 5.3.1　Gauss–Newton 法**

1. 给定解的初始估计 $x^{(1)}$，置 $k=1$。
2. 如果 $x^{(k)}$ 满足终止条件，则停算。
3. 解方程组 $J_k^TJ_kd=-J_k^Tr_k$，得 $d_k$。
4. 置 $x^{(k+1)}=x^{(k)}-(J_k^TJ_k)^{-1}J_k^Tr_k$，$k\gets k+1$，转步 2。

### 算法 5.3.3　阻尼 Gauss–Newton 法（第 11 页）

牛顿法的收敛性难以保证。如果引入线搜索步长规则，在一定的条件下，能保证算法收敛到平稳点。

1. 给定解的初始估计 $x^{(1)}$，置 $k=1$。
2. 如果 $x^{(k)}$ 满足终止条件，则停算。
3. 解方程组 $J_k^TJ_kd=-J_k^Tr_k$，得 $d_k$，并置 $s_k=d_k$。
4. 沿 $s_k$ 进行线搜索，确定步长 $\alpha_k$，置 $x^{(k+1)}=x^{(k)}+\alpha_k s_k$，$k\gets k+1$，转步 2。

> **校注**　第 10、11 页步 3 的方程右端均印作 $J_k^T r_k$。按第 2 页的残量定义和第 10 页的更新式，下降步应取负号。

<a id="sec-4"></a>

## 5.4 非线性最小二乘问题的 Levenberg–Marquardt 法（第 12–13 页）

Gauss–Newton 法要求 Jacobian 矩阵 $J(x_k)$ 列满秩。Levenberg–Marquardt 法通过求解以下方程来克服这个困难。

$$
(J_k^TJ_k+\mu I)d=-J_k^T r_k.
$$

上述方程确定的方向 $d_k$ 介于 Gauss–Newton 方向和最速下降方向之间，这样的方向是 $x^{(k)}$ 处的下降方向。

### 如何确定阻尼参数？（第 14 页）

**定理 5.4.1**　设 $d_k$ 是 L-M 方程对某一给定 $\mu>0$ 的解，则 $d_k$ 也是下述信赖域问题的全局最优解。

$$
\begin{cases}\min_d q(d)=\frac{1}{2}\| J_kd+r_k\|^2,\\
\text{s.t.}\quad\| d\|\le\| d_k\|.\end{cases}
$$

通过调整信赖域半径 $\Delta_k$ 来修正 $\mu_k$，得到信赖域型的 L-M 算法。

![信赖域步与线搜索方向示意图](figures/ch5/p14-65.png)

### 算法 5.4.2　解非线性最小二乘问题的信赖域方法（第 15 页）

1. 给定参数 $0<\eta_1<\eta_2<1$，$0<\gamma_1<1<\gamma_2$，$\Delta_{\max}>0$，初始点 $x^{(1)}$ 以及初始信赖域 $\Delta_1$，置 $k=1$。
2. 如果 $x^{(k)}$ 满足终止条件，则停算。
3. 对信赖域 $\Delta_k$ 解信赖域子问题，得解 $d_k$。
4. 计算 $\operatorname{Pred}(d_k)$ 和 $\operatorname{Ared}(d_k)$，以及 $\rho_k$。
5. 如果 $\rho_k<\eta_1$，置 $\Delta_k\gets\gamma_1\Delta_k$，转步 3。
6. 置 $x^{(k+1)}=x^{(k)}+d_k$，并按下式更新半径。

$$
\Delta_{k+1}=\begin{cases}\min\{\gamma_2\Delta_k,\Delta_{\max}\},&\rho_k\ge\eta_2\ \text{且}\ \| d_k\|=\Delta_k,\\
\Delta_k,&\text{其他情形}.\end{cases}
$$

置 $k\gets k+1$，转步 2。

### L-M 方法（第 16 页）

类似地，我们也可以得到 L-M 方法。

1. 给定参数 $0<\eta_1<\eta_2<1$，$0<\gamma_1<1<\gamma_2$，初始点 $x^{(1)}$ 以及初始 $\mu_1$，置 $k=1$。
2. 如果 $x^{(k)}$ 满足终止条件，则停算。
3. 解 L-M 方程 $(J_k^TJ_k+\mu_k I)d=-J_k^Tr_k$，得 $d_k$。
4. 计算 $\operatorname{Pred}(d_k)$ 和 $\operatorname{Ared}(d_k)$，以及 $\rho_k$。
5. 如果 $\rho_k<\eta_1$，置 $\mu_k\gets\gamma_2\mu_k$，转步 3。
6. 置 $x^{(k+1)}=x^{(k)}+d_k$，并按下式更新参数。

$$
\mu_{k+1}=\begin{cases}\gamma_1\mu_k,&\rho_k>\eta_2,\\
\mu_k,&\text{其他情形}.\end{cases}
$$

置 $k\gets k+1$，转步 2。

> **校注**　第 15、16 页把下降量之比也记为 $r_k$，此处用 $\rho_k$ 与残量向量区分。第 16 页步 5 原作 $\mu_{k+1}=\gamma_2\mu_k$，因需回到本轮步 3 重算，写作更新当前 $\mu_k$。

### 信赖域方法（第 17 页）

可以直接求解信赖域问题

$$
\begin{cases}\min_d q(d)=\frac{1}{2}\| J_kd+r_k\|^2,\\
\text{s.t.}\quad\| d\|\le\Delta_k.\end{cases}
$$

**Dog-leg Method**

1. 牛顿点？
2. 柯西点？

等价于求解 L-M 方程，L-M 方法本质上为信赖域方法。

<a id="sec-5"></a>

## 最小二乘问题数值作业（第 18 页）

**1．用最小二乘法解问题**

$$
\min_x\sum_{i=1}^{11}\bigl(y_i-\tilde f(x,t_i)\bigr)^2,\qquad\tilde f(x,t)=\frac{x_1(t^2+x_2t)}{t^2+x_3t+x_4}.
$$

| $i$ | $t_i$ | $y_i$ |
|---:|---:|---:|
| 1 | 4.0000 | 0.1957 |
| 2 | 2.0000 | 0.1947 |
| 3 | 1.0000 | 0.1735 |
| 4 | 0.5000 | 0.1600 |
| 5 | 0.2500 | 0.0844 |
| 6 | 0.1670 | 0.0627 |
| 7 | 0.1250 | 0.0456 |
| 8 | 0.1000 | 0.0342 |
| 9 | 0.0833 | 0.0323 |
| 10 | 0.0714 | 0.0235 |
| 11 | 0.0625 | 0.0246 |

### 2．用最小二乘法解问题（第 19 页）

$$
\min_x\sum_{i=1}^m r_i^2(x).
$$

$$
\begin{aligned} r_i(x)&=x_3e^{-t_ix_1}-x_4e^{-t_ix_2}+x_6e^{-t_ix_5}-y_i,\\
t_i&=0.1i,\\
y_i&=e^{-t_i}-5e^{-10t_i}+3e^{-4t_i},\\
m&=7,\quad n=6.\end{aligned}
$$

### 数值作业要求（15%）（第 20 页）

1. 采用我们介绍过的无约束优化方法。
2. 可执行的文件（多个文件放在一个文件夹中）。
3. 数值作业报告，包括所使用优化方法说明（流程图）、优化执行情况、算法性能分析（收敛性）。**附加**　不同算法性能比较。
