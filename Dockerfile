FROM nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04

ARG CUDA_VERSION=cuda-11.8
ARG ROS_VERSION=humble
ARG PYTHON_VERSION=python3
ARG TZ=Asia/Tokyo

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=${TZ}
ENV TERM=xterm-256color

ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=all

RUN groupadd -g 992 render || true
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

RUN apt update -y \
    && apt upgrade -y \
    && apt install -y --no-install-recommends \
    mesa-utils \
    x11-apps \
    git \
    vim \
    build-essential \
    curl \
    ca-certificates \
    wget \
    gnupg2 \
    lsb-release \ 
    mesa-utils \
    net-tools \
    iputils-ping \
    python3-pip \
    python3-tk \
    && rm -rf /var/lib/apt/lists/*

RUN apt-get update -y \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
    libglvnd-dev libglvnd-dev \
    libgl1-mesa-dev \
    libegl1-mesa-dev \
    libgles2-mesa-dev \
    && rm -rf /var/lib/apt/lists/*

RUN ln -s /usr/bin/python3.8 /usr/bin/python

ENV PATH="/usr/local/${CUDA_VERSION}/bin:${PATH}"
ENV LD_LIBRARY_PATH="/usr/local/${CUDA_VERSION}/lib64:$LD_LIBRARY_PATH"

## Install ROS #################
RUN apt update -y && apt install -y locales curl software-properties-common
RUN locale-gen en_US en_US.UTF-8
RUN update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
ENV LANG=en_US.UTF-8

RUN add-apt-repository universe

# 変数定義からインストールまでを1つのRUNで繋ぐ
RUN export ROS_APT_SOURCE_VERSION=$(curl -s https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest | grep -F "tag_name" | awk -F'"' '{print $4}') && \
    curl -fL -o /tmp/ros2-apt-source.deb "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/ros2-apt-source_${ROS_APT_SOURCE_VERSION}.$(. /etc/os-release && echo ${UBUNTU_CODENAME:-${VERSION_CODENAME}})_all.deb" && \
    dpkg -i /tmp/ros2-apt-source.deb

RUN apt update -y && apt install -y ros-${ROS_VERSION}-desktop ros-humble-rmw-cyclonedds-cpp

################################

RUN apt-get update -y && apt-get install -y sudo

ARG USERNAME=ubuntu
ARG USER_UID=1000
ARG USER_GID=$USER_UID

# /etc/sudoers.d/ の下にユーザー名のファイルを作り、適切な権限(0440)を付与する（推奨される安全な方法）
RUN echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

RUN groupadd --gid ${USER_GID} ${USERNAME} \
    && useradd --uid ${USER_UID} --gid $USER_GID -m -s /bin/bash ${USERNAME}

RUN chown -R ${USERNAME}:${USERNAME} /home/${USERNAME}

# 3. プロンプトに色を付ける設定 (ユーザー名が緑色、パスが青色になります)
# .bashrc に PS1 環境変数を追記してプロンプトのフォーマットと色を上書きします
RUN echo 'export PS1="\[\e[01;32m\]\u@\h\[\e[00m\]:\[\e[01;34m\]\w\[\e[00m\]\$ "' >> /home/${USERNAME}/.bashrc

#WORKDIRはcdのような感じ
WORKDIR /home/${USERNAME}
# 4. コンテナ起動時のデフォルトユーザーを切り替え
USER ${USERNAME}

# RUN wget https://github.com/Kitware/CMake/releases/download/v3.21.4/cmake-3.21.4.tar.gz
# RUN tar -xvf cmake-3.21.4.tar.gz && rm -f cmake-3.21.4.tar.gz
# WORKDIR /home/${USERNAME}/cmake-3.21.4
# RUN bash bootstrap && make && make install

# PATHに ~/.local/bin を追加 (pip installでインストールされるスクリプト用)
ENV PATH="/home/${USERNAME}/.local/bin:${PATH}"
ENV PATH="/usr/local/cuda/bin:$PATH"
ENV LD_LIBRARY_PATH="/usr/local/cuda/lib64:$LD_LIBRARY_PATH"

# CUDA ToolKit
# RUN wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-ubuntu2204.pin
# RUN mv cuda-ubuntu2204.pin /etc/apt/preferences.d/cuda-repository-pin-600
# RUN wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda-repo-ubuntu2204-11-8-local_11.8.0-520.61.05-1_amd64.deb
# RUN dpkg -i cuda-repo-ubuntu2204-11-8-local_11.8.0-520.61.05-1_amd64.deb
# RUN cp /var/cuda-repo-ubuntu2204-11-8-local/cuda-*-keyring.gpg /usr/share/keyrings/
# RUN apt-get update -y
# RUN apt-get -y install cuda

# Gaussian Splatting
RUN git clone https://github.com/graphdeco-inria/gaussian-splatting --recursive
RUN python3 -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118

RUN echo "source /opt/ros/${ROS_VERSION}/setup.bash" >> /home/${USERNAME}/.bashrc
RUN echo "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp" >> /home/${USERNAME}/.bashr
