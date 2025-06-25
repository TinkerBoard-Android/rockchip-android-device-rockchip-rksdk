#!/bin/bash
usage()
{
    echo "USAGE: [-U] [-CK] [-A] [-p] [-o] [-u] [-S] [-v VERSION_NAME]  "
    echo "No ARGS means use default build option                  "
    echo "WHERE: -U = build uboot                                 "
    echo "       -C = build kernel with Clang                     "
    echo "       -K = build kernel                                "
    echo "       -A = build android                               "
    echo "       -p = will build packaging in IMAGE      "
    echo "       -o = build OTA package                           "
    echo "       -u = build update.img                            "
    echo "       -v = build android with 'user' or 'userdebug'    "
    echo "       -d = huild kernel dts name    "
    echo "       -V = build version    "
    echo "       -J = build jobs    "
    echo "       -S = spl-new    "
    exit 1
}

# Returns the value of ENV if set,
# Otherwise returns the value of get_build_var
get_env_or_build_var() {
    local name="$1"
    local value
    if [ -n "${!name}" ]; then
        value="${!name}"
        echo "+++++ Received $name=$value +++++" >&2
    else
        value=$(get_build_var "$name")
        echo "+++++ Get var $name=$value +++++" >&2
    fi
    printf '%s\n' "$value"
}

BUILD_UBOOT=false
BUILD_KERNEL_WITH_CLANG=false
BUILD_KERNEL=false
BUILD_ANDROID=false
BUILD_UPDATE_IMG=false
BUILD_OTA=false
BUILD_PACKING=false
KERNEL_DTS=""
BUILD_VERSION=""
BUILD_JOBS=16
NEW_SPL=""

BUILD_VARIANT=$TARGET_BUILD_VARIANT
TARGET_PRODUCT=$TARGET_PRODUCT

# check pass argument
while getopts "USCKABpouv:d:V:J:" arg
do
    case $arg in
        U)
            echo "will build u-boot"
            BUILD_UBOOT=true
            ;;
        C)
            echo "will build kernel with Clang"
            BUILD_KERNEL=true
            BUILD_KERNEL_WITH_CLANG=true
            ;;
        K)
            echo "will build kernel"
            BUILD_KERNEL_WITH_CLANG=true
            BUILD_KERNEL=true
            ;;
        A)
            echo "will build android"
            BUILD_ANDROID=true
            ;;
        B)
            echo "will build AB Image"
            BUILD_AB_IMAGE=true
            ;;
        p)
            echo "will build packaging in IMAGE"
            BUILD_PACKING=true
            ;;
        o)
            echo "will build ota package"
            BUILD_OTA=true
            ;;
        u)
            echo "will build update.img"
            BUILD_UPDATE_IMG=true
            ;;
        v)
            BUILD_VARIANT=$OPTARG
            ;;
        V)
            BUILD_VERSION=$OPTARG
            ;;
        d)
            KERNEL_DTS=$OPTARG
            ;;
        J)
            BUILD_JOBS=$OPTARG
            ;;
	S)
            NEW_SPL="--spl-new"
            ;;
        ?)
            usage ;;
    esac
done

source build/envsetup.sh >/dev/null

#set jdk version
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export PATH=$JAVA_HOME/bin:$PATH
export PATH=$ANDROID_BUILD_TOP/prebuilts/clang/host/linux-x86/clang-r487747c/bin:$PATH
export CLASSPATH=.:$JAVA_HOME/lib:$JAVA_HOME/lib/tools.jar

# GRF
PRODUCT_BUILDING_GRF=`get_env_or_build_var PRODUCT_BUILDING_GRF`

if [ "$BUILD_ANDROID" = true ] ; then
# source environment and chose target product
BUILD_NUMBER=`get_env_or_build_var BUILD_NUMBER`
BUILD_ID=`get_env_or_build_var BUILD_ID`
# only save the version code
SDK_VERSION=`get_env_or_build_var CURRENT_SDK_VERSION`
BUILD_AB_IMAGE=`get_env_or_build_var BOARD_USES_AB_IMAGE`
fi

KERNEL_VERSION=`get_env_or_build_var PRODUCT_KERNEL_VERSION`
LOCAL_KERNEL_PATH=kernel-$KERNEL_VERSION

if [ "$BUILD_KERNEL" = true ] ; then
BUILD_GKI=`get_env_or_build_var BOARD_BUILD_GKI`
KERNEL_ARCH=`get_env_or_build_var PRODUCT_KERNEL_ARCH`
KERNEL_DEFCONFIG=`get_env_or_build_var PRODUCT_KERNEL_CONFIG`
if [ "$KERNEL_DTS" = "" ] ; then
KERNEL_DTS=`get_env_or_build_var PRODUCT_KERNEL_DTS`
fi
echo "-------------------KERNEL_VERSION:$KERNEL_VERSION"
echo "-------------------KERNEL_DTS:$KERNEL_DTS"
fi

if [ "$BUILD_UBOOT" = true ] ; then
UBOOT_DEFCONFIG=`get_env_or_build_var PRODUCT_UBOOT_CONFIG`
fi

if [ "$BUILD_UPDATE_IMG" = true ] ; then
TARGET_BOARD_PLATFORM=`get_env_or_build_var TARGET_BOARD_PLATFORM`
FLASH_TYPE=`get_env_or_build_var BOARD_ROCKCHIP_FLASH_TYPE`
fi

PACK_TOOL_DIR=RKTools/linux/Linux_Pack_Firmware
IMAGE_PATH=rockdev/Image-$TARGET_PRODUCT
export PROJECT_TOP=`gettop`

lunch $TARGET_PRODUCT-$BUILD_VARIANT

DATE=$(date  +%Y%m%d.%H%M)
STUB_PATH=Image/"$TARGET_PRODUCT"_"$BUILD_VARIANT"_"$KERNEL_DTS"_"$BUILD_VERSION"_"$DATE"
STUB_PATH="$(echo $STUB_PATH | tr '[:lower:]' '[:upper:]')"
export STUB_PATH=$PROJECT_TOP/$STUB_PATH
export STUB_PATCH_PATH=$STUB_PATH/PATCHES

# build uboot
if [ "$BUILD_UBOOT" = true ] ; then
echo "start build uboot: $UBOOT_DEFCONFIG"
cd u-boot && make clean &&  make mrproper &&  make distclean && make $UBOOT_DEFCONFIG && ./make.sh $NEW_SPL && cd -
if [ $? -eq 0 ]; then
    echo "Build uboot ok! $NEW_SPL"
else
    echo "Build uboot failed!"
    exit 1
fi
fi

if [ "$BUILD_KERNEL_WITH_CLANG" = true ] ; then
if [ "$KERNEL_ARCH" = "arm64" ]; then
    ADDON_ARGS="CROSS_COMPILE=aarch64-linux-gnu- LLVM=1 LLVM_IAS=1"
else
    ADDON_ARGS="CC=clang LD=ld.lld"
fi
fi
# build kernel
if [ "$BUILD_KERNEL" = true ] ; then
echo "Start build kernel"
cd $LOCAL_KERNEL_PATH && make clean && make $ADDON_ARGS ARCH=$KERNEL_ARCH $KERNEL_DEFCONFIG && make $ADDON_ARGS ARCH=$KERNEL_ARCH $KERNEL_DTS.img -j$BUILD_JOBS && cd -
if [ $? -eq 0 ]; then
    echo "Build kernel ok!"
else
    echo "Build kernel failed!"
    exit 1
fi
if [ "$BUILD_GKI" = true ] ; then
	cd mkcombinedroot && ./copy_moduls.sh && cd -
	if [ $? -eq 0 ]; then
    		echo "copy kernel modules succeed!"
	else
    		echo "copy kernel modules failed!"
    		exit 1
	fi
fi
# build exteranl wifi driver
LOCAL_EXT_WIFI_DRIVER_PATH=external/wifi_driver
LOCAL_WIFI_DRIVER_PATH=$LOCAL_KERNEL_PATH/drivers/net/wireless/rockchip_wlan
if [ -d $LOCAL_EXT_WIFI_DRIVER_PATH ]; then
source $LOCAL_EXT_WIFI_DRIVER_PATH/set_android_version.sh $LOCAL_EXT_WIFI_DRIVER_PATH
echo "Start build exteranl wifi driver"
cd $LOCAL_EXT_WIFI_DRIVER_PATH && make $ADDON_ARGS ARCH=$KERNEL_ARCH -C ../../$LOCAL_KERNEL_PATH M=$PWD clean && cd -
cd $LOCAL_EXT_WIFI_DRIVER_PATH && make $ADDON_ARGS ARCH=$KERNEL_ARCH -C ../../$LOCAL_KERNEL_PATH M=$PWD -j$BUILD_JOBS && cd -
find $LOCAL_EXT_WIFI_DRIVER_PATH -name "*.ko" > $LOCAL_EXT_WIFI_DRIVER_PATH/wifi.load
find $LOCAL_WIFI_DRIVER_PATH -name "*.ko" >> $LOCAL_EXT_WIFI_DRIVER_PATH/wifi.load
# strip debug info of ko
find "$LOCAL_EXT_WIFI_DRIVER_PATH" -type f -name "*.ko" | while read -r ko_file; do
    echo "Stripping debug info of $ko_file"
    llvm-strip --strip-debug "$ko_file"
done
if [ $? -eq 0 ]; then
    echo "Build exteranl wifi driver ok!"
else
    echo "Build exteranl wifi driver failed!"
    exit 1
fi
fi

if [ "$PRODUCT_BUILDING_GRF" = true ] ; then
    echo "Skip building rvcam on GRF..."
else
# build rvcam driver
export BOARD_ROCKCHIP_VEHICLE=`get_build_var BOARD_ROCKCHIP_VEHICLE`
export BOARD_ROCKCHIP_VEHICLE_MOS=`get_build_var BOARD_ROCKCHIP_VEHICLE_MOS`
LOCAL_EXT_RVCAM_DRIVER_PATH=$PROJECT_TOP/hardware/rockchip/rvcam/drivers
if [ -d $LOCAL_EXT_RVCAM_DRIVER_PATH ]; then
echo "Start build exteranl rvcam driver"
cd $LOCAL_EXT_RVCAM_DRIVER_PATH && make $ADDON_ARGS ARCH=$KERNEL_ARCH -C $PROJECT_TOP/$LOCAL_KERNEL_PATH M=$PWD clean && cd -
cd $LOCAL_EXT_RVCAM_DRIVER_PATH && make $ADDON_ARGS ARCH=$KERNEL_ARCH -C $PROJECT_TOP/$LOCAL_KERNEL_PATH M=$PWD modules -j$BUILD_JOBS && cd -
if [ $? -eq 0 ]; then
    mkdir -p $LOCAL_EXT_RVCAM_DRIVER_PATH/prebuilts/$KERNEL_VERSION
    find $LOCAL_EXT_RVCAM_DRIVER_PATH -type f -not -path "$LOCAL_EXT_RVCAM_DRIVER_PATH/prebuilts/*" -name "*.ko" | xargs -i cp -rf {} $LOCAL_EXT_RVCAM_DRIVER_PATH/prebuilts/$KERNEL_VERSION/
    echo "Build exteranl rvcam driver ok!"
else
    echo "Build exteranl rvcam driver failed!"
    # exit 1
fi
fi
fi # GRF
unset BOARD_ROCKCHIP_VEHICLE
unset export BOARD_ROCKCHIP_VEHICLE_MOS

if [ "$KERNEL_ARCH" = "arm64" ]; then
    KERNEL_DEBUG=$LOCAL_KERNEL_PATH/arch/arm64/boot/Image
else
    KERNEL_DEBUG=$LOCAL_KERNEL_PATH/arch/arm/boot/zImage
fi
cp -rf $KERNEL_DEBUG $OUT/kernel
fi

if [ "$BUILD_KERNEL" = true ] ; then
echo "package resoure.img with charger images"
cd u-boot && ./scripts/pack_resource.sh ../$LOCAL_KERNEL_PATH/resource.img && cp resource.img ../$LOCAL_KERNEL_PATH/resource.img && cd -

IS_VEHICLE=`get_env_or_build_var BOARD_ROCKCHIP_VEHICLE`
LOGO_VEHICLE_PATH=`get_env_or_build_var TARGET_DEVICE_DIR`
if [ "$IS_VEHICLE" = true ]; then
./$LOGO_VEHICLE_PATH/pack_resource.sh ./$LOCAL_KERNEL_PATH/resource.img && cp resource.img ./$LOCAL_KERNEL_PATH/resource.img
fi
fi

# build android
if [ "$BUILD_ANDROID" = true ] ; then
    # build OTA
    if [ "$BUILD_OTA" = true ] ; then
        INTERNAL_OTA_PACKAGE_OBJ_TARGET=obj/PACKAGING/target_files_intermediates/$TARGET_PRODUCT-target_files-*.zip
        INTERNAL_OTA_PACKAGE_TARGET=$TARGET_PRODUCT-ota-*.zip
        if [ "$BUILD_AB_IMAGE" = true ] ; then
            echo "make ab image and generate ota package"
            make installclean
            make -j$BUILD_JOBS
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi

            make dist -j$BUILD_JOBS
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi
            ./mkimage_ab.sh ota
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi
        else
            echo "generate ota package"
	    make installclean
	    make -j$BUILD_JOBS
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi
	    make dist -j$BUILD_JOBS
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi
            ./mkimage.sh ota
            # check the result of make
            if [ $? -eq 0 ]; then
                echo "Build android ok!"
            else
                echo "Build android failed!"
                exit 1
            fi
        fi
        cp $OUT/$INTERNAL_OTA_PACKAGE_TARGET $IMAGE_PATH/
        cp $OUT/$INTERNAL_OTA_PACKAGE_OBJ_TARGET $IMAGE_PATH/
    else # regular build without OTA
      if [ "$PRODUCT_BUILDING_GRF" = true ] ; then
        echo "start build grf target file"
        rm -rf out/dist
        make installclean
        make dist
      else
        echo "start build android"
        make installclean
        make -j$BUILD_JOBS
      fi
      # check the result of make
      if [ $? -eq 0 ]; then
          echo "Build android ok!"
      else
          echo "Build android failed!"
          exit 1
      fi
    fi
else # repack boot
if [ "$BUILD_KERNEL" = true ] ; then
if [ "$BUILD_GKI" = "true"] ; then
    make vendorbootimage
    make vendorbootimage_debug
else
    make bootimage
    make bootimage_debug
fi
fi
fi # Android

if [ "$PRODUCT_BUILDING_GRF" != true ] ; then
if [ "$BUILD_OTA" != true ] ; then
	# mkimage.sh
	echo "make and copy android images"
	PRODUCT_KERNEL_ARCH=$KERNEL_ARCH PRODUCT_KERNEL_PATH=$LOCAL_KERNEL_PATH BOARD_BUILD_GKI=$BUILD_GKI ./mkimage.sh
	if [ $? -eq 0 ]; then
		echo "Make image ok!"
	else
		echo "Make image failed!"
		exit 1
	fi
fi
fi

if [ "$BUILD_UPDATE_IMG" = true ] ; then
    mkdir -p $PACK_TOOL_DIR/rockdev/Image/
    cp -f $IMAGE_PATH/* $PACK_TOOL_DIR/rockdev/Image/

    echo "Make update.img"
    if [[ $TARGET_PRODUCT =~ "PX30" ]]; then
	cd $PACK_TOOL_DIR/rockdev && ./mkupdate.sh px30 Image
    elif [[ $TARGET_PRODUCT =~ "rk356x_box" ]]; then
	if [ "$BUILD_AB_IMAGE" = true ] ; then
		cd $PACK_TOOL_DIR/rockdev && ./mkupdate_ab_$TARGET_PRODUCT.sh
	else
		cd $PACK_TOOL_DIR/rockdev && ./mkupdate_$TARGET_PRODUCT.sh
	fi
    else
		cd $PACK_TOOL_DIR/rockdev && ./mkupdate.sh $TARGET_BOARD_PLATFORM Image $FLASH_TYPE
    fi

    if [ $? -eq 0 ]; then
        echo "Make update image ok!"
    else
        echo "Make update image failed!"
        exit 1
    fi
    cd -
    mv $PACK_TOOL_DIR/rockdev/update.img $IMAGE_PATH/ -f
    rm $PACK_TOOL_DIR/rockdev/Image -rf
fi

if [ "$BUILD_PACKING" = true ] ; then
echo "make and copy packaging in IMAGE "

mkdir -p $STUB_PATH
mkdir -p $STUB_PATH/IMAGES/
cp $IMAGE_PATH/* $STUB_PATH/IMAGES/

#Generate patches

.repo/repo/repo forall  -c "$PROJECT_TOP/device/rockchip/common/gen_patches_body.sh"
.repo/repo/repo manifest -r -o out/commit_id.xml
#Copy stubs
cp out/commit_id.xml $STUB_PATH/manifest_${DATE}.xml

mkdir -p $STUB_PATCH_PATH/kernel
cp $LOCAL_KERNEL_PATH/.config $STUB_PATCH_PATH/kernel
cp $LOCAL_KERNEL_PATH/vmlinux $STUB_PATCH_PATH/kernel

cp build.sh $STUB_PATH/build.sh
#Save build command info
echo "Build as $LOCAL_KERNEL_PATH"                                                                   >> $STUB_PATH/build_cmd_info.txt
echo "uboot:   ./make.sh $UBOOT_DEFCONFIG"                                                           >> $STUB_PATH/build_cmd_info.txt
echo "kernel:  make ARCH=$KERNEL_ARCH $KERNEL_DEFCONFIG && make ARCH=$KERNEL_ARCH $KERNEL_DTS.img"   >> $STUB_PATH/build_cmd_info.txt
echo "android: lunch $TARGET_PRODUCT-$BUILD_VARIANT && make installclean && make"                    >> $STUB_PATH/build_cmd_info.txt
echo "version: $SDK_VERSION"                                                                         >> $STUB_PATH/build_cmd_info.txt
echo "finger:  $BUILD_ID/$BUILD_NUMBER/$BUILD_VARIANT"                                               >> $STUB_PATH/build_cmd_info.txt
fi
