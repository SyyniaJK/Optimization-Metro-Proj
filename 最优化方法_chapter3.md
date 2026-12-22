# 第 3 章　线性搜索与信赖域

*最优化方法 · 第 3 章课件转录 · 原 PDF 共 38 页*

**目录**

- [线性搜索](#sec-1)　2–7 页
- [0.618 法和 Fibonacci 法](#sec-2)　8–13 页
- [逐次插值逼近法](#sec-3)　14–19 页
- [不精确线搜索法](#sec-4)　20–27 页
- [3.7 信赖域方法简介](#sec-5)　28–37 页
- [第三章作业](#sec-6)　38 页

<a id="sec-1"></a>

## 线性搜索（第 2–3 页）

多维目标函数的极值点，都需要通过一系列的迭代完成。

$$
x^{(k+1)}=x^{(k)}+\alpha_k d_k.
$$

- **方向**　下降方向 $d_k$。
- **步长**　由线性搜索决定。给定搜索方向 $d_k$，确定步长因子 $\alpha_k$，称为关于 $\alpha$ 的线性搜索问题。

线性搜索对整个算法的收敛速度、精度有重要的影响，因此线性搜索是优化方法的重要基础。

### 基于线性搜索的下降算法的基本思路（第 4 页）

0. 给定初始点 $x^{(0)}$，$k=0$。
1. 判断 $x^{(k)}$ 是否满足终止条件。是，则终止。否，转步 2。
2. 寻找 $x^{(k)}$ 处的下降方向 $d_k$。
3. 选择合适的步长 $\alpha_k>0$，使得 $f(x^{(k)}+\alpha_k d_k)<f(x^{(k)})$。
4. 令 $x^{(k+1)}=x^{(k)}+\alpha_k d_k$，$k\gets k+1$，转步 1。

### 线性搜索目标（第 5 页）

使目标函数沿方向 $d_k$ 达到极小，即

$$
\alpha_k=\arg\min_{\alpha>0} f(x^{(k)}+\alpha d_k).
$$

或者取 $\alpha>0$，并使得

$$
\varphi '(\alpha)=\nabla f(x^{(k)}+\alpha d_k)^T d_k=0.
$$

线搜索分为**精确线搜索**和**非精确线搜索**。

### 搜索区间的定义（第 6 页）

搜索区间是指包含 $\alpha^*$ 的单峰区间（single basin），记为 $[a,b]$。在该区间内函数只有一个极值点，呈现“高—低—高”的特征。

课件表述为，在区间 $[a,b]$ 内任取一点 $c$，都有

$$
f(a)\ge f(c)\le f(b).
$$

> **校注**　单峰性本身不能保证任意内点都满足上式。确定搜索区间时，需找到满足该式的内点 $c$。

![单峰函数示意图](figures/ch3/p06-22.png)

### 搜索区间的确定（进退法）（第 7 页）

0. 选取初始点 $\alpha_0$ 和初始步长 $h$。
1. 令 $\alpha_1=\alpha_0$，$\alpha_2=\alpha_0+h$，计算 $f(\alpha_1)$ 和 $f(\alpha_2)$。
2. 比较两个函数值，按下列两种情况作前进或后退运算。

**前进**　如果 $f(\alpha_1)\ge f(\alpha_2)$，课件取极小点在 $\alpha_2$ 的右边，方向正确。令 $\alpha_3=\alpha_2+h$，并计算 $f(\alpha_3)$。如果 $f(\alpha_3)\ge f(\alpha_2)$，则满足“高—低—高”，区间为 $[\alpha_1,\alpha_3]$。否则加大步长，直到满足“高—低—高”。

![进退法的前进运算](figures/ch3/p07-26.png)

**后退**　如果 $f(\alpha_1)\le f(\alpha_2)$，课件取极小点在 $\alpha_1$ 的左边，方向错误。令 $\alpha_3=\alpha_1-h$，并计算 $f(\alpha_3)$。如果 $f(\alpha_3)\ge f(\alpha_1)$，则满足“高—低—高”，区间为 $[\alpha_3,\alpha_2]$。否则加大步长，直到满足“高—低—高”。

![进退法的后退运算](figures/ch3/p07-28.png)

<a id="sec-2"></a>

## 0.618 法和 Fibonacci 法（第 8–9 页）

**0.618 法**　设包含极小点 $\alpha^*$ 的搜索区间 $[a,b]$ 为单峰区间。0.618 法的思想是选取两个对称点 $\lambda$ 和 $\mu$，通过比较 $\varphi(\lambda)$ 和 $\varphi(\mu)$ 的大小，保持单峰性，删除一部分区域。重复这个过程，直到得到极小点的近似值。

$$
b_k-\lambda_k=\mu_k-a_k,\qquad\varphi(\lambda_k)=f(x^{(k)}+\lambda_k d_k).
$$

> **校注**　原页第二式右端也用 $\varphi$，此处按第 5 页用 $f$ 表示多维目标函数。

![单峰区间内的两个对称试探点](figures/ch3/p09-34.png)

### 区间的缩减（第 10 页）

- **情形 1**　若 $\varphi(\lambda_k)\le\varphi(\mu_k)$，则取 $a_{k+1}=a_k$，$b_{k+1}=\mu_k$，即新区间为 $[a_k,\mu_k]$。
- **情形 2**　若 $\varphi(\lambda_k)>\varphi(\mu_k)$，则取 $a_{k+1}=\lambda_k$，$b_{k+1}=b_k$，即新区间为 $[\lambda_k,b_k]$。

要求两种取法的区间缩减率相同。

$$
\begin{aligned}\mu_k-a_k&=b_k-\lambda_k, &\mu_k&=a_k+\tau(b_k-a_k),\\
 b_{k+1}-a_{k+1}&=\tau(b_k-a_k),&\lambda_k&=a_k+(1-\tau)(b_k-a_k).\end{aligned}
$$

如果 $\tau\approx0.618$，则只需重新计算一个试探点处的函数值。

### 0.618 法的步骤（第 11 页）

**步 0**　选取初始搜索区间 $[a_0,b_0]$ 和精度要求 $\varepsilon$。计算两个初始试探点

$$
\lambda_0=a_0+0.382(b_0-a_0),\quad\mu_0=a_0+0.618(b_0-a_0).
$$

计算 $\varphi(\mu_0)$ 和 $\varphi(\lambda_0)$，令 $k=0$。

**步 1**　比较目标函数值。若 $\varphi(\lambda_k)\le\varphi(\mu_k)$，转步 2，否则转步 3。

**步 2**　如果 $|\mu_k-a_k|\le\varepsilon$，终止，输出 $\mu_k$。否则令

$$
\begin{aligned} a_{k+1}&=a_k,\quad b_{k+1}=\mu_k,\\
\mu_{k+1}&=\lambda_k,\quad\lambda_{k+1}=a_{k+1}+0.382(b_{k+1}-a_{k+1}).\end{aligned}
$$

计算 $\varphi(\lambda_{k+1})$，令 $k\gets k+1$，转步 1。

**步 3**　如果 $|b_k-\lambda_k|\le\varepsilon$，终止，输出 $\lambda_k$。否则令

$$
\begin{aligned} a_{k+1}&=\lambda_k,\quad b_{k+1}=b_k,\\
\lambda_{k+1}&=\mu_k,\quad\mu_{k+1}=a_{k+1}+0.618(b_{k+1}-a_{k+1}).\end{aligned}
$$

计算 $\varphi(\mu_{k+1})$，令 $k\gets k+1$，转步 1。

> **校注**　原页步 2 和步 3 末尾均印作“转步 2”。每轮更新后需要重新比较函数值，故改为“转步 1”。

### Fibonacci 法（第 12 页）

Fibonacci 法思想和黄金分割法类似，区别在于缩短率采用 Fibonacci 数列。Fibonacci 数列满足

$$
F_0=F_1=1,\qquad F_{k+1}=F_k+F_{k-1},\quad k=1,2,\ldots
$$

Fibonacci 法中的计算公式为

$$
\begin{aligned}\lambda_k&=a_k+\frac{F_{n-k-1}}{F_{n-k+1}}(b_k-a_k),\\
 \mu_k&=a_k+\frac{F_{n-k}}{F_{n-k+1}}(b_k-a_k),\qquad k=1,2,\ldots,n-1.\end{aligned}
$$

### 区间缩短率与终止条件（第 13 页）

Fibonacci 法的区间缩短关系为

$$
b_{k+1}-a_{k+1}=\frac{F_{n-k}}{F_{n-k+1}}(b_k-a_k).
$$

终止条件为 $b_n-a_n\le\delta$。

$$
\begin{aligned} b_n-a_n&=\frac{F_1}{F_2}(b_{n-1}-a_{n-1})\\
&=\frac{F_1}{F_2}\frac{F_2}{F_3}\cdots\frac{F_{n-1}}{F_n}(b_1-a_1)\\
&=\frac{1}{F_n}(b_1-a_1)\le\delta.\end{aligned}
$$

$$
F_n\ge\frac{b_1-a_1}{\delta }.
$$

**算法思路**

1. 给出搜索区间的界限 $\delta$。
2. 得到 $F_n$ 和迭代次数 $n$。
3. 逐步缩减搜索区间。

<a id="sec-3"></a>

## 逐次插值逼近法（第 14–15 页）

**三点二次插值法**　设包含极小点 $\alpha^*$ 的搜索区间 $[a,b]$ 为单峰区间，给定三点 $\alpha_1,\alpha_2,\alpha_3$ 满足

$$
\alpha_1<\alpha_2<\alpha_3,\qquad\varphi(\alpha_1)>\varphi(\alpha_2)<\varphi(\alpha_3).
$$

利用三点的值构造二次函数

$$
q(\alpha)=a\alpha^2+b\alpha+c.
$$

![目标函数、二次插值曲线及其极小点](figures/ch3/p15-71.png)

### 三点二次插值法的系数与极小点（第 16 页）

记 $\varphi_i=\varphi(\alpha_i)$，则

$$
a=-\frac{(\alpha_2-\alpha_3)\varphi_1+(\alpha_3-\alpha_1)\varphi_2+(\alpha_1-\alpha_2)\varphi_3}{(\alpha_1-\alpha_2)(\alpha_2-\alpha_3)(\alpha_3-\alpha_1)}.
$$

$$
b=\frac{(\alpha_2^2-\alpha_3^2)\varphi_1+(\alpha_3^2-\alpha_1^2)\varphi_2+(\alpha_1^2-\alpha_2^2)\varphi_3}{(\alpha_1-\alpha_2)(\alpha_2-\alpha_3)(\alpha_3-\alpha_1)}.
$$

$$
\alpha '=-\frac{b}{2a}.
$$

如果 $\varphi(\alpha ')\approx\varphi(\alpha_2)$，表示搜索区间很小，收敛准则满足。否则，缩小搜索区间。

### 三点二次插值法的步骤（第 17 页）

0. 给出 $\alpha_1,\alpha_2,\alpha_3$。
1. 计算 $\bar\alpha$（即上页的 $\alpha '$），记 $\bar\varphi=\varphi(\bar\alpha)$。
2. 比较 $\bar\alpha$ 和 $\alpha_2$。如果 $\bar\alpha>\alpha_2$，转步 3，否则转步 4。
3. 如果 $\bar\varphi<\varphi_2$，令 $\alpha_1\gets\alpha_2$，$\alpha_2\gets\bar\alpha$。否则令 $\alpha_3\gets\bar\alpha$。转步 5。
4. 如果 $\bar\varphi<\varphi_2$，令 $\alpha_3\gets\alpha_2$，$\alpha_2\gets\bar\alpha$。否则令 $\alpha_1\gets\bar\alpha$。转步 5。
5. 如果收敛准则满足，终止，取 $\alpha^*=\bar\alpha$。否则转步 1。

### 例 3-1　二次插值法（第 18 页）

用二次插值法求

$$
\min_{t\ge0}\varphi(t)=t^3-3t+2
$$

的近似最优解。设搜索区间为 $[0,3]$，初始插值点为 $2$，$\varepsilon=0.05$。表中粗体为原页标红的新插值点。

| $\alpha_1$ | 较小内点 | 较大内点 | $\alpha_3$ |
|---:|---:|---:|---:|
| 0 | **0.9000** | 2.0000 | 3.0000 |
| 0 | **0.8276** | 0.9000 | 2.0000 |
| 0.8276 | 0.9000 | **0.9658** | 2.0000 |
| 0.9000 | 0.9658 | **0.9831** | 2.0000 |

![例 3-1 的函数曲线与插值点](figures/ch3/p18-85.png)

### 两点二次插值法（第 19 页）

$$
q(\alpha)=a\alpha^2+b\alpha+c,\qquad q'(\alpha)=2a\alpha+b.
$$

可采用下列两组条件之一。

$$
\begin{cases} q(\alpha_1)=a\alpha_1^2+b\alpha_1+c,\\
q(\alpha_2)=a\alpha_2^2+b\alpha_2+c,\\
q'(\alpha_1)=2a\alpha_1+b.\end{cases}\qquad\begin{cases} q(\alpha_1)=a\alpha_1^2+b\alpha_1+c,\\
q'(\alpha_1)=2a\alpha_1+b,\\
q'(\alpha_2)=2a\alpha_2+b.\end{cases}
$$

<a id="sec-4"></a>

## 不精确线搜索法（第 20–21 页）

**出发点**　精确线搜索需要耗费较长的时间，过分追求线搜索的精度反而会降低整个算法的效率。不精确线搜索法放松对 $\alpha_k$ 的追求，只要求每一步有**充分下降**即可。

非精确搜索的基本要求是 $\varphi(\alpha_k)<\varphi(0)$，且 $\alpha_k$ 不能太大，也不能太小。

### Goldstein 准则（第 22 页）

$$
\begin{cases}\varphi(\alpha_k)\le\varphi(0)+\rho\alpha_k\varphi '(0),\\
\varphi(\alpha_k)\ge\varphi(0)+(1-\rho)\alpha_k\varphi '(0),\end{cases}\qquad0<\rho<\frac{1}{2}.
$$

![Goldstein 准则的两条界线](figures/ch3/p22-96.png)

**算法 3.5.1**

1. 选取初始点 $\alpha_0$，计算 $\varphi(0)$ 和 $\varphi '(0)$，置 $k=0$。
2. 检验 $\alpha_k$ 是否满足准则 1，满足则转步 3。否则令 $a_{k+1}=a_k$，$b_{k+1}=\alpha_k$，转步 4。
3. 检验 $\alpha_k$ 是否满足准则 2，满足则停止。否则令 $a_{k+1}=\alpha_k$，$b_{k+1}=b_k$，转步 4。
4. 令 $\alpha_{k+1}=\frac{a_{k+1}+b_{k+1}}{2}$，置 $k\gets k+1$。

### Wolfe 准则与强 Wolfe 准则（第 23 页）

**Wolfe 准则**

$$
\begin{cases}\varphi(\alpha_k)\le\varphi(0)+\rho\alpha_k\varphi '(0),&0<\rho<\frac{1}{2},\\
\varphi '(\alpha_k)\ge\sigma\varphi '(0),&\rho<\sigma<1.\end{cases}
$$

**强 Wolfe 准则**

$$
\begin{cases}\varphi(\alpha_k)\le\varphi(0)+\rho\alpha_k\varphi '(0),&0<\rho<\frac{1}{2},\\
|\varphi '(\alpha_k)|\le\sigma |\varphi '(0)|,&\rho<\sigma<1.\end{cases}
$$

参数取 $\rho=0.1$，$\sigma\in [0.6,0.8]$。

![Wolfe 准则中的充分下降和斜率条件](figures/ch3/p23-105.png)

### Armijo 准则（第 24 页）

给定 $\beta\in(0,1)$，令步长因子为 $\alpha=\beta^m\tau$，其中 $m$ 为满足下列不等式的最小非负整数（$0<\rho<\frac{1}{2}$，$\tau>0$）。

$$
\varphi(\beta^m\tau)\le\varphi(0)+\rho\beta^m\tau\varphi '(0).
$$

**算法 3.5.3（基于 Armijo 准则）**

0. 给定 $\beta$、$\rho$ 和 $\tau$，置 $k=0$，$m_k=0$。
1. 判断上述不等式是否成立，成立转步 3，否则转步 2。
2. 令 $m_{k+1}=m_k+1$，$k\gets k+1$，转步 1。
3. 取 $\alpha=\beta^{m_k}\tau$，算法终止。

> **校注**　原页标题拼作 Armoji，首行写作 $\alpha=\beta^m$。按不等式和步 3，保留初始步长 $\tau$。

### 线搜索算法的框架（第 25 页）

0. 选取初始点 $x^{(0)}$，设定容许误差 $\varepsilon$。
1. 检验终止条件，若满足则终止，否则转步 2。
2. 确定下降方向 $d_k$，使 $d_k^T g(x^{(k)})<0$。
3. 确定步长因子 $\alpha_k$。可选精确搜索策略 $\alpha_k=\arg\min_{\alpha>0}f(x^{(k)}+\alpha d_k)$，或非精确线搜索策略，如 Wolfe 准则等。
4. 更新迭代点 $x^{(k+1)}=x^{(k)}+\alpha_k d_k$。

> **校注**　原页步 0 和步 4 左侧均写作 $x^{(k)}$，这里按第 4 页区分初始点和新迭代点。

### 线搜索方法的收敛性与 Zoutendijk 定理（第 26 页）

为了保证线搜索算法的全局收敛性，搜索方向 $d_k$ 和步长 $\alpha_k$ 需要满足一定的条件。

**Zoutendijk 定理**　设 $\{x^{(k)}\}$ 是由线搜索方法产生的点列，$f(x)$ 有下界，$g(x)$ 在水平集 $L(x^{(0)})$ 上存在，且 Lipschitz 连续。

$$
\| g(x)-g(\tilde x)\|\le L\| x-\tilde x\|,\qquad\forall x,\tilde x\in L(x^{(0)}).
$$

如果线搜索方法满足以下条件

1. 方向 $d_k$ 和 $-g_k$ 的夹角 $\theta_k$ 满足 $\cos\theta_k>\delta$，$\delta>0$，其中 $\cos\theta_k=-\frac{g_k^Td_k}{\| d_k\|\cdot\| g_k\|}$。
2. 步长采用精确线搜索或非精确线搜索。

则有

$$
\sum_{k=0}^\infty\cos^2\theta_k\| g(x^{(k)})\|^2<\infty.
$$

> **校注**　原页未细列非精确线搜索的条件。应用该定理时需满足相应步长条件，例如 Wolfe 准则。

### Zoutendijk 定理的推论（第 27 页）

Zoutendijk 定理表示

$$
\cos^2\theta_k\| g(x^{(k)})\|^2\to0.
$$

如果 $d_k$ 能保证与 $-g_k$ 的夹角不到 $90^\circ$，且一致地满足

$$
\theta_k\le\frac{\pi }{2}-\mu,\quad\mu>0,
$$

则有

$$
\cos\theta_k\ge\sin(\mu)=\delta,\qquad g(x^{(k)})\to0.
$$

<a id="sec-5"></a>

## 3.7 信赖域方法简介（第 28–29 页）

**基本思路**　在当前点 $x^{(k)}$ 的邻域

$$
\Omega_k=\{x\mid\| x-x^{(k)}\|\le\Delta_k\}
$$

用二次模型近似目标函数 $f(x)$，在这个邻域内获得近似最小步 $s_k$，则有

$$
x^{(k+1)}=x^{(k)}+s_k.
$$

![信赖域步、线搜索方向和两组等高线](figures/ch3/p29-137.png)

### 信赖域方法的二次模型子问题（第 30 页）

$$
\begin{aligned}\min_s\quad &q^k(s)=f(x^{(k)})+g(x^{(k)})^Ts+\frac{1}{2} s^TB_k s\\
\text{s.t.}\quad &\| s\|\le\Delta_k.\end{aligned}
$$

$B_k$ 为对称矩阵，是 Hesse 矩阵或其近似。

1. 如何选择合适的信赖域半径 $\Delta_k$？
2. 如何求解二次模型的最小点 $s_k$？

### 信赖域半径（第 31 页）

根据模型函数 $q^k(s)$ 对目标函数的拟合程度来调整信赖域半径 $\Delta_k$。

解 $s_k$ 造成的目标函数下降量为

$$
\operatorname{Ared}_k=f(x^{(k)})-f(x^{(k)}+s_k).
$$

模型函数下降量为

$$
\operatorname{Pred}_k=q^k(0)-q^k(s_k).
$$

两者的比值为

$$
r_k=\frac{\operatorname{Ared}_k}{\operatorname{Pred}_k}.
$$

$r_k$ 越接近 1，模型拟合的程度越好。

### 调整信赖域半径（第 32 页）

根据 $r_k$ 的取值，调整信赖域的半径。

$$
\Delta_{k+1}=\begin{cases}\gamma_1\Delta_k,&r_k\le\eta_1,\\
\Delta_k,&\eta_1<r_k<\eta_2,\\
\min(\gamma_2\Delta_k,\bar\Delta),&r_k\ge\eta_2,\ \| s_k\|=\Delta_k.\end{cases}
$$

$$
\eta_1=0.25,\quad\eta_2=0.75,\quad\gamma_1=0.25,\quad\gamma_2=2.
$$

> **校注**　原页未列 $r_k\ge\eta_2$ 且 $\| s_k\|<\Delta_k$ 的情形。按第 5 章算法 5.4.2，此时保持半径不变。

### 算法 3.7.1　信赖域算法（第 33 页）

0. 选取初始参数 $0<\eta_1<\eta_2<1$，$0<\gamma_1<1<\gamma_2$。给定初始点 $x^{(0)}$ 和误差容限 $\varepsilon$，初始信赖域 $\Delta_0$ 和信赖域上界 $\bar\Delta$，令 $k=0$。
1. 如果 $\| g_k\|\le\varepsilon$，停算，否则转步 2。
2. 求解子问题，得到 $s_k$。
3. 计算 $f(x^{(k)}+s_k)$ 和 $r_k$，按下式更新迭代点。

$$
x^{(k+1)}=\begin{cases} x^{(k)}+s_k,&r_k\ge\eta_1,\\
x^{(k)},&\text{其他情形}.\end{cases}
$$

**步 4**　根据 $r_k$ 校正信赖域半径 $\Delta_{k+1}$。

**步 5**　令 $k\gets k+1$，返回步 1。

### 求解子问题（一）基于柯西点的算法（第 34 页）

在信赖域 $\Delta_k$ 内找到下降点 $s_k$。对于二次模型

$$
q^k(s)=f(x^{(k)})+g_k^Ts+\frac{1}{2} s^TB_k s,
$$

指定沿 $-g_k$ 方向，令 $s=-\alpha g_k$。

**Ⅰ**　若 $g_k^TB_k g_k\le0$，则 $q^k(s)$ 关于 $\alpha\ge0$ 单调下降，最小值取在信赖域的边界。

$$
s_k=-\frac{\Delta_k}{\| g_k\|}g_k.
$$

**Ⅱ**　若 $g_k^TB_k g_k>0$，则 $q^k(s)$ 是关于 $\alpha$ 的凸二次函数，存在极小点 $\alpha_k=\| g_k\|^2/(g_k^TB_k g_k)$。

**柯西点**

$$
s_k^c=-\alpha_k g_k=-\frac{\| g_k\|^2}{g_k^TB_k g_k}g_k.
$$

$$
s_k=\begin{cases} s_k^c=-\frac{\| g_k\|^2}{g_k^TB_k g_k}g_k,&\| s_k^c\|\le\Delta_k,\\
-\frac{\Delta_k}{\| g_k\|}g_k,&\| s_k^c\|>\Delta_k.\end{cases}
$$

### 求解子问题（二）折线法（Dog-leg Method）（第 35 页）

如果 $B_k$ 正定，可以直接获得模型最优解，即**牛顿点**

$$
s_k^N=-B_k^{-1}g_k.
$$

1. 如果 $\| s_k^c\|\ge\Delta_k$，还是取 $s_k=-\frac{\Delta_k}{\| g_k\|}g_k$。
2. 如果 $\| s_k^c\|<\Delta_k$，同时 $\| s_k^N\|\le\Delta_k$，取 $s_k=s_k^N$。
3. 如果 $\| s_k^c\|<\Delta_k$，但是 $\| s_k^N\|>\Delta_k$，取 $s_k$ 为从 $s_k^c$ 到 $s_k^N$ 的线段上经过信赖域边界的那一点。

$$
s_k=s_k^c+\lambda(s_k^N-s_k^c),\quad\| s_k\|=\Delta_k.
$$

![折线路径与最优轨迹示意图](figures/ch3/p35-176.png)

### 双折线法（第 36 页）

$$
s_k^{\tilde N}=\eta s_k^N,\quad\eta\in [\gamma,1],\qquad\gamma=\frac{\| g_k\|^4}{(g_k^TB_k g_k)(g_k^TB_k^{-1}g_k)}.
$$

**例 3.9.1**　设 $f(x)=x_1^4+x_1^2+x_2^2$，$x^{(k)}=[1,1]^T$，$\Delta_k=\frac{1}{2}$，试用双折线法求 $x^{(k+1)}$。

### 信赖域方法收敛性的说明（第 37 页）

*原页仅列此标题。*

<a id="sec-6"></a>

## 第三章作业（第 38 页）

《第二版》

- 习题 3　数值实现 Fibonacci 法（程序和迭代结果）。
- 习题 6、7。
- 习题 9（折线法）。

## 课本习题

### 第 3 题

写出 Fibonacci 法的计算过程和 C 程序（或 MATLAB、FORTRAN 程序）。

### 第 6 题

设 $\varphi(t) = 1 - te^{-t^2}$，区间为 $[0,1]$。试用三点二次插值法极小化 $\varphi(t)$。

### 第 7 题

设 $\varphi(t) = -2t^3 + 21t^2 - 60t + 50$。

（1）用 Goldstein 方法极小化 $\varphi(t)$，$t_0 = 0.5$，$\rho = 0.1$。

（2）用 Wolfe 方法极小化 $\varphi(t)$，$t_0 = 0.5$，$\rho = 0.1$，$\sigma = 0.8$。

### 第 9 题

设 $f(x) = \frac{1}{2}x_1^2 + x_2^2$。设初始点 $x_0 = (1,1)^{\mathrm{T}}$。对于（1）$\Delta_0 = 1$，（2）$\Delta_0 = \frac{5}{4}$，

（i）用折线法计算下一个迭代点 $x_1$；

（ii）用双折线法计算下一个迭代点 $x_1$。
