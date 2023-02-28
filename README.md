# Motion Control

### 依赖
[Python3](https://www.python.org/) <br>
[VUnit](http://vunit.github.io/) <br>
[Lattice Diamond 3.12](https://www.latticesemi.com/latticediamond) 项目必须的IDE，同时也包含了单元测试的依赖(ip library及内置的仿真工具modelsim)。 <br>
Diamond安装完成后注意和`ci/run_unit_tests`比对。


### 工程目录结构
```text
.
├── ci                     ci相关脚本文件
├── src
│ ├─── ip/                 diamond生成的ip
│ │    └─ tb_*.v           diamond生成ip时test bench，应被加入工程，方便在diamond里仿真
│ ├**─ *_tb.sv             手写vunit单元测试文件，不能在diamond下仿真，不应被加入diamond工程
│ └**─ *.v                 模块实现文件，每新增一个都应加入diamond工程
├── unit-testing.py        vunit测试入口定义
```


### How to Run
1. 编辑工程<br>
>在Diamond里选择打开工程，选择工程根目录下的MotionControl.ldf即可。
2. 跑单元测试(目前只支持Linux，Windows需自行在ci下创建`run_unit_tests.bat`)
>终端里运行<br>
> `./ci/run_unit_tests.sh`

