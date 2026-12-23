\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{shureport}[2026/11/13 Shanghai University course report]
\LoadClass[10pt,a4paper]{article}
\RequirePackage[UTF8,fontset=none,scheme=plain,heading=false]{ctex}
\RequirePackage[preprint,nonatbib]{neurips_2026}
\geometry{a4paper}
% Apply the A4 margins after the template's begin-document geometry hook.
\AtBeginDocument{\newgeometry{left=23mm,right=23mm,top=22mm,bottom=22mm,footskip=24pt}}
% Prefer the Windows fonts of the original design. TeX Live can use the bundled substitutes.
\IfFontExistsTF{Times New Roman}{
  \setmainfont{Times New Roman}\setsansfont{Times New Roman}
}{
  \setmainfont{TeX Gyre Termes}\setsansfont{TeX Gyre Termes}
}
\IfFontExistsTF{Consolas}{\setmonofont{Consolas}[Scale=MatchLowercase]}{\setmonofont{Latin Modern Mono}}
\IfFontExistsTF{SimSun}{
  \setCJKmainfont{SimSun}[AutoFakeBold=1.8]\setCJKmonofont{SimSun}
}{
  \setCJKmainfont{FandolSong-Regular.otf}[BoldFont=FandolSong-Bold.otf]
  \setCJKmonofont{FandolFang-Regular.otf}
}
\IfFontExistsTF{SimHei}{
  \setCJKsansfont{SimHei}\setCJKfamilyfont{hei}{SimHei}[BoldFont=SimHei]
}{
  \setCJKsansfont{FandolHei-Regular.otf}[BoldFont=FandolHei-Bold.otf]
  \setCJKfamilyfont{hei}{FandolHei-Regular.otf}[BoldFont=FandolHei-Bold.otf]
}
\providecommand\heiti{\CJKfamily{hei}}
\RequirePackage{amsmath,amssymb,unicode-math}
\IfFontExistsTF{Cambria Math}{\setmathfont{Cambria Math}}{\setmathfont{Latin Modern Math}}
\RequirePackage{graphicx,trimclip,booktabs,tabularx,array,longtable,xcolor,multicol}
\RequirePackage{enumitem,needspace,placeins,float,xurl,etoolbox,indentfirst}
\RequirePackage[unicode,hidelinks,bookmarksnumbered]{hyperref}
% Keep the NeurIPS title rules and heading hierarchy in the A4 adaptation.
\makeatletter
\patchcmd{\normalsize}{\@setfontsize\normalsize\@xpt\@xipt}{\@setfontsize\normalsize\@xpt{15}}{}{\ClassError{shureport}{Cannot patch body leading}{}}
\patchcmd{\section}{\large\bf\raggedright}{\large\bfseries\heiti\raggedright}{}{\ClassError{shureport}{Cannot patch section font}{}}
\patchcmd{\subsection}{\normalsize\bf\raggedright}{\normalsize\bfseries\heiti\raggedright}{}{\ClassError{shureport}{Cannot patch subsection font}{}}
\patchcmd{\subsubsection}{\normalsize\bf\raggedright}{\normalsize\bfseries\heiti\raggedright}{}{\ClassError{shureport}{Cannot patch subsubsection font}{}}
\patchcmd{\abstract}{\large\bf Abstract}{\large\bfseries\heiti\SHUAbstractName}{}{\ClassError{shureport}{Cannot patch abstract heading}{}}
\patchcmd{\abstract}{\begin{quote}}{\begin{SHUAbstractQuote}}{}{\ClassError{shureport}{Cannot patch abstract opening}{}}
\patchcmd{\endabstract}{\end{quote}}{\end{SHUAbstractQuote}}{}{\ClassError{shureport}{Cannot patch abstract closing}{}}
\patchcmd{\l@section}{\bfseries}{\bfseries\heiti}{}{}
\patchcmd{\l@section}{\addvspace{1.0em \@plus\p@}}{\addvspace{.55em}}{}{}
\renewcommand{\@noticestring}{Course Report}
\newlength\SHUTitleBottomSkip
\setlength\SHUTitleBottomSkip{0.12in}
\patchcmd{\@maketitle}{\vskip 0.3in \@minus 0.1in}{\vskip\SHUTitleBottomSkip}{}{\ClassError{shureport}{Cannot patch title spacing}{}}
\newcommand\SHUSecondTitle[2]{%
  \begingroup\setlength\SHUTitleBottomSkip{0.3in minus 0.1in}%
  \title{#1}\author{#2}\@maketitle\endgroup}
\setlength\@fptop{0pt}
\setlength\@fpsep{12pt}
\setlength\@fpbot{0pt plus 1fil}
\makeatother
\AtBeginDocument{\normalsize\setlength{\parindent}{2\ccwd}}
\newcommand\SHUAbstractName{Abstract}
\newlength\SHUAbstractIndent
\newenvironment{SHUAbstractQuote}{%
  \list{}{\rightmargin\leftmargin\listparindent\SHUAbstractIndent\itemindent\listparindent
    \ifdim\SHUAbstractIndent=0pt \topsep=0pt \partopsep=0pt \fi}%
  \item\relax
}{\endlist}
\newenvironment{SHUAbstract}[1]{%
  \renewcommand\SHUAbstractName{#1}%
  \ifstrequal{#1}{摘要}{\setlength\SHUAbstractIndent{2\ccwd}}{\fontsize{10}{11}\selectfont}%
  \begin{abstract}%
}{\end{abstract}}
\setlength\emergencystretch{3em}
\frenchspacing
\setcounter{secnumdepth}{3}
\setcounter{tocdepth}{2}
\renewcommand\contentsname{目录}
\counterwithin{figure}{section}
\counterwithin{table}{section}
\counterwithin{equation}{section}
\renewcommand\thefigure{\arabic{section}-\arabic{figure}}
\renewcommand\thetable{\arabic{section}-\arabic{table}}
\renewcommand\figurename{图}
\renewcommand\tablename{表}
\graphicspath{{figures/}}
% Trim white borders from the displayed box without rescaling the figure.
\newcommand\OptCroppedFigure[6][1]{%
  \clipbox{#2\width #3\height #4\width #5\height}{%
    \includegraphics[width=#1\linewidth,height=.56\textheight,keepaspectratio]{#6}}}
\pagestyle{plain}
\setlist[enumerate]{leftmargin=2em,itemsep=2pt,topsep=4pt,parsep=0pt}
\setlist[itemize]{leftmargin=2em,itemsep=2pt,topsep=4pt,parsep=0pt}
\urlstyle{same}
\Urlmuskip=0mu plus 1mu\relax
\newcommand\code[1]{{\ttfamily\small #1}}
\newcommand\upcite[1]{\textsuperscript{[#1]}}
\newenvironment{ReportReferences}{\begingroup\small\raggedright\begin{list}{[\arabic{enumi}]}{\usecounter{enumi}\setlength\leftmargin{1.9em}\setlength\labelwidth{1.6em}\setlength\labelsep{.3em}\setlength\itemsep{5pt}\setlength\parsep{0pt}}}{\end{list}\endgroup}
\endinput
