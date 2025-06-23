#!/bin/bash
set -e

. build/envsetup.sh >/dev/null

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
    fi
    printf '%s\n' "$value"
}

export PATH=$ANDROID_BUILD_PATHS:$PATH
TARGET_PRODUCT=`get_env_or_build_var TARGET_PRODUCT`
TARGET_DEVICE_DIR=`get_env_or_build_var TARGET_DEVICE_DIR`
PRODUCT_KERNEL_ARCH=`get_env_or_build_var PRODUCT_KERNEL_ARCH`
TARGET_BASE_PARAMETER_IMAGE=`get_env_or_build_var TARGET_BASE_PARAMETER_IMAGE`
TARGET_AUTO_PQ_IMAGE=`get_env_or_build_var TARGET_AUTO_PQ_IMAGE`
HIGH_RELIABLE_RECOVERY_OTA=`get_env_or_build_var HIGH_RELIABLE_RECOVERY_OTA`
BOARD_AVB_ENABLE=`get_env_or_build_var BOARD_AVB_ENABLE`
PRODUCT_USE_DYNAMIC_PARTITIONS=`get_env_or_build_var PRODUCT_USE_DYNAMIC_PARTITIONS`
KERNEL_SRC_PATH=`get_env_or_build_var TARGET_PREBUILT_KERNEL`
KERNEL_PATH=`get_env_or_build_var PRODUCT_KERNEL_PATH`
BUILD_GKI=`get_env_or_build_var BOARD_BUILD_GKI`

echo TARGET_PRODUCT=$TARGET_PRODUCT
echo TARGET_BASE_PARAMETER_IMAGE==$TARGET_BASE_PARAMETER_IMAGE
echo TARGET_AUTO_PQ_IMAGE==$TARGET_AUTO_PQ_IMAGE
echo HIGH_RELIABLE_RECOVERY_OTA=$HIGH_RELIABLE_RECOVERY_OTA
echo BOARD_AVB_ENABLE=$BOARD_AVB_ENABLE
TARGET="withoutkernel"
if [ "$1"x != ""x  ]; then
         TARGET=$1
fi

IMAGE_PATH=rockdev/Image-$TARGET_PRODUCT
UBOOT_PATH=u-boot
rm -rf $IMAGE_PATH
mkdir -p $IMAGE_PATH

FSTYPE=ext4
echo system filesysystem is $FSTYPE

BOARD_CONFIG=device/rockchip/common/device.mk

PARAMETER=${TARGET_DEVICE_DIR}/parameter.txt

if [ "$BUILD_GKI" = "true" ]; then
	if [ -f ${TARGET_DEVICE_DIR}/config_gki.cfg ]; then
		FLASH_CONFIG_FILE=${TARGET_DEVICE_DIR}/config_gki.cfg
	else
		FLASH_CONFIG_FILE=device/rockchip/common/build/rockchip/config_gki.cfg
	fi

else
	if [ -f ${TARGET_DEVICE_DIR}/config.cfg ]; then
		FLASH_CONFIG_FILE=${TARGET_DEVICE_DIR}/config.cfg
	else
		FLASH_CONFIG_FILE=device/rockchip/common/build/rockchip/config.cfg
	fi
fi

[ $(id -u) -eq 0 ] || FAKEROOT=fakeroot

BOOT_OTA="ota"

[ $TARGET != $BOOT_OTA -a $TARGET != "withoutkernel" ] && echo "unknow target[${TARGET}],exit!" && exit 0

    if [ ! -f $OUT/kernel ]
    then
	    echo "kernel image not fount![$OUT/kernel] "
        read -p "copy kernel from TARGET_PREBUILT_KERNEL[$KERNEL_SRC_PATH] (y/n) n to exit?"
        if [ "$REPLY" == "y" ]
        then
            [ -f $KERNEL_SRC_PATH ]  || \
                echo -n "fatal! TARGET_PREBUILT_KERNEL not eixit! " || \
                echo -n "check you configuration in [${BOARD_CONFIG}] " || exit 0

            cp ${KERNEL_SRC_PATH} $OUT/kernel

        else
            exit 0
        fi
    fi

copy_images() {
if [ ! -f "$1" ]; then
    echo "skip copy images: $1"
else
    echo "create $2..."
    cp -a $1 $2
    echo "done."
fi
}

copy_images_from_out() {
    copy_images $OUT/$1 $IMAGE_PATH/$1
}

echo "create dtbo.img..."
if [ ! -f "$OUT/dtbo.img" ]; then
BOARD_DTBO_IMG=$OUT/rebuild-dtbo.img
else
BOARD_DTBO_IMG=$OUT/dtbo.img
fi
cp -a $BOARD_DTBO_IMG $IMAGE_PATH/dtbo.img
echo "done."

copy_images $KERNEL_PATH/resource.img $IMAGE_PATH/resource.img
copy_images_from_out init_boot.img
copy_images_from_out pvmfw.img
copy_images_from_out boot.img
copy_images_from_out boot-debug.img
copy_images_from_out vendor_boot.img
copy_images_from_out vendor_boot-debug.img
copy_images_from_out recovery.img
copy_images_from_out super.img
copy_images $OUT/userdata.img $IMAGE_PATH/data.img

if [ ! "$PRODUCT_USE_DYNAMIC_PARTITIONS" = "true" ]; then
copy_images_from_out system.img
copy_images_from_out system_ext.img
copy_images_from_out vendor.img
copy_images_from_out odm.img
copy_images_from_out product.img
fi

echo "create vbmeta.img..."
if [ "$BOARD_AVB_ENABLE" = "true" ]; then
cp -a $OUT/vbmeta.img $IMAGE_PATH/vbmeta.img
else
echo "BOARD_AVB_ENABLE is false, use default vbmeta.img"
cp -a device/rockchip/common/vbmeta.img $IMAGE_PATH/vbmeta.img
fi

echo -n "create misc.img.... "
cp -a rkst/Image/misc.img $IMAGE_PATH/misc.img
cp -a rkst/Image/pcba_small_misc.img $IMAGE_PATH/pcba_small_misc.img
cp -a rkst/Image/pcba_whole_misc.img $IMAGE_PATH/pcba_whole_misc.img
echo "done."

if [ -f rkbin/img/amp/amp.img ]
then
echo -n "create amp.img.... "
cp -a rkbin/img/amp/amp.img $IMAGE_PATH/amp.img
echo "done."
fi

if [ -f $UBOOT_PATH/uboot.img ]
then
	echo "create uboot.img..."
	cp -a $UBOOT_PATH/uboot.img $IMAGE_PATH/uboot.img
else
	echo "$UBOOT_PATH/uboot.img not fount! Please make it from $UBOOT_PATH first!"
fi

if [ -f $UBOOT_PATH/trust_nand.img ]
then
        echo "create trust.img..."
        cp -a $UBOOT_PATH/trust_nand.img $IMAGE_PATH/trust.img
elif [ -f $UBOOT_PATH/trust_with_ta.img ]
then
        echo "create trust.img..."
        cp -a $UBOOT_PATH/trust_with_ta.img $IMAGE_PATH/trust.img
elif [ -f $UBOOT_PATH/trust.img ]
then
        echo "create trust.img..."
        cp -a $UBOOT_PATH/trust.img $IMAGE_PATH/trust.img
else    
        echo "$UBOOT_PATH/trust.img not fount! Please make it from $UBOOT_PATH first!"
fi

if [ "$HIGH_RELIABLE_RECOVERY_OTA" = "true" ]; then
	if [ -f $UBOOT_PATH/uboot_ro.img ]
	then
		echo -n "HIGH_RELIABLE_RECOVERY_OTA is true. create uboot_ro.img..."
		cp -a $UBOOT_PATH/uboot_ro.img $IMAGE_PATH/uboot_ro.img
		cp -a $IMAGE_PATH/trust.img $IMAGE_PATH/trust_ro.img
		echo "done."
	else
		echo "$UBOOT_PATH/uboot_ro.img not fount! Please make it from $UBOOT_PATH first!"
	fi
fi

if [ -f $UBOOT_PATH/*_loader_*.bin ]
then
        echo "create loader..."
        cp -a $UBOOT_PATH/*_loader_*.bin $IMAGE_PATH/MiniLoaderAll.bin
else
	if [ -f $UBOOT_PATH/*loader*.bin ]; then
		echo "create loader..."
		cp -a $UBOOT_PATH/*loader*.bin $IMAGE_PATH/MiniLoaderAll.bin
	elif [ "$TARGET_PRODUCT" == "px3" -a -f $UBOOT_PATH/RKPX3Loader_miniall.bin ]; then
        echo "create loader..."
        cp -a $UBOOT_PATH/RKPX3Loader_miniall.bin $IMAGE_PATH/MiniLoaderAll.bin
	else
        echo "$UBOOT_PATH/*MiniLoaderAll_*.bin not fount! Please make it from $UBOOT_PATH first!"
	fi
fi

if [ -f $FLASH_CONFIG_FILE ]
then
    echo "create config.cfg..."
    cp -a $FLASH_CONFIG_FILE $IMAGE_PATH/config.cfg
else
    echo "$FLASH_CONFIG_FILE not fount!"
fi

if [ -f $PARAMETER ]
then
				if [ "$HIGH_RELIABLE_RECOVERY_OTA" = "true" ]; then
	        echo -n "create parameter...HIGH_RELIABLE_RECOVERY_OTA is ture. "
	        echo -n "create parameter from hrr..."
	        if [ -f $PARAMETER ]; then
						cp -a ${TARGET_DEVICE_DIR}/parameter_hrr.txt $IMAGE_PATH/parameter.txt
						echo "done."
	        else
						echo "${TARGET_DEVICE_DIR}/parameter_hrr.txt not fount! Please make it from ${TARGET_DEVICE_DIR} first!"
	        fi
	      else
					echo -n "create parameter..."
	        cp -a $PARAMETER $IMAGE_PATH/parameter.txt
	        echo "done."
	      fi
else
    if [ -f $OUT/parameter.txt ]; then
        cp -a $OUT/parameter.txt $IMAGE_PATH/parameter.txt
    else
        echo "$PARAMETER not fount!"
    fi
fi

SHARED_LIBRARIES_DIR=out/host/linux-x86/lib64
JAVA_LIBRARIES_DIR=out/host/linux-x86/framework
OTA_KEY_DIR=build/target/product/security

if [ $TARGET == $BOOT_OTA ]; then
    echo "create update_loader.zip.."
    python build/tools/releasetools/package_loader_zip.py  $IMAGE_PATH/MiniLoaderAll.bin  $IMAGE_PATH/update_loader_unsigned.zip
    java -Djava.library.path=$SHARED_LIBRARIES_DIR -jar $JAVA_LIBRARIES_DIR/signapk.jar -w $OTA_KEY_DIR/testkey.x509.pem $OTA_KEY_DIR/testkey.pk8 $IMAGE_PATH/update_loader_unsigned.zip $IMAGE_PATH/update_loader.zip
    rm $IMAGE_PATH/update_loader_unsigned.zip
    echo "done."
fi

if [ "$TARGET_BASE_PARAMETER_IMAGE"x != ""x ]
then
    if [ -f $TARGET_BASE_PARAMETER_IMAGE ]
    then
        echo -n "create baseparameter..."
        cp -a $TARGET_BASE_PARAMETER_IMAGE $IMAGE_PATH/baseparameter.img
        echo "done."
    else
        echo "$TARGET_BASE_PARAMETER_IMAGE not fount!"
    fi
fi

if [ "$TARGET_AUTO_PQ_IMAGE"x != ""x ]
then
    if [ -f $TARGET_AUTO_PQ_IMAGE ]
    then
        echo -n "create auto pq..."
        cp -a $TARGET_AUTO_PQ_IMAGE $IMAGE_PATH/autopq.img
        echo "done."
    else
        echo "$TARGET_AUTO_PQ_IMAGE not fount!"
    fi
fi

if [ $TARGET == $BOOT_OTA ]
then
if [ "$PRODUCT_USE_DYNAMIC_PARTITIONS" = "true" ]; then
    cp -rf  $OUT/obj/PACKAGING/super.img_intermediates/super.img  $IMAGE_PATH/
fi
echo -n "create system.img boot.img oem.img vendor.img dtbo.img vbmeta.img for OTA..."
cp -rf  $OUT/obj/PACKAGING/target_files_intermediates/*-target_files*/IMAGES/*.img  $IMAGE_PATH/
rm -rf  $IMAGE_PATH/cache.img
rm -rf  $IMAGE_PATH/recovery-two-step.img
if [ "$PRODUCT_USE_DYNAMIC_PARTITIONS" = "true" ]; then
    rm -rf  $IMAGE_PATH/super_empty.img
fi
if [ "$BOARD_AVB_ENABLE" = "true" ]; then
    echo "AVB Enable"
    cp -rf  $OUT/obj/PACKAGING/target_files_intermediates/*-target_files*/VENDOR/etc/recovery.img  $IMAGE_PATH/
fi
echo "done."
fi

IS_EBOOK=`get_env_or_build_var BUILD_WITH_RK_EBOOK`
ebook_logo_py="device/rockchip/common/ebook_logo/ebook_logo.py"
rkcfa_core_py="device/rockchip/common/ebook_logo/rkcfa_core.py"
ebook_logo_tool="python $ebook_logo_py"
if [ $IS_EBOOK == "true" ]; then
    if [ -f ${TARGET_DEVICE_DIR}/waveform.img ]; then
        cp ${TARGET_DEVICE_DIR}/waveform.img $IMAGE_PATH/
    fi
    if [ -f $ebook_logo_py ] && [ -f $rkcfa_core_py ]; then
        EBOOK_PANEL_WIDTH=`get_env_or_build_var EBOOK_PANEL_WIDTH`; EBOOK_PANEL_WIDTH=${EBOOK_PANEL_WIDTH:-0}
        EBOOK_PANEL_HEIGHT=`get_env_or_build_var EBOOK_PANEL_HEIGHT`; EBOOK_PANEL_HEIGHT=${EBOOK_PANEL_HEIGHT:-0}
        EBOOK_PANEL_COLOR=`get_env_or_build_var EBOOK_PANEL_COLOR`; EBOOK_PANEL_COLOR=${EBOOK_PANEL_COLOR:-0}
        EBOOK_PANEL_ORIENTATION=`get_env_or_build_var EBOOK_PANEL_ORIENTATION`; EBOOK_PANEL_ORIENTATION=${EBOOK_PANEL_ORIENTATION:-0}
        EINK_LOGO_PATH=${TARGET_DEVICE_DIR}/eink_logo/
        echo "create logo.img for uboot/charging/kernel logo"
        $ebook_logo_tool --uboot-logo $EINK_LOGO_PATH/uboot_logo/uboot.bmp --kernel-logo $EINK_LOGO_PATH/kernel_logo/kernel.bmp --charge-logo $EINK_LOGO_PATH/uboot_logo/battery_0.bmp $EINK_LOGO_PATH/uboot_logo/battery_1.bmp $EINK_LOGO_PATH/uboot_logo/battery_2.bmp $EINK_LOGO_PATH/uboot_logo/battery_3.bmp $EINK_LOGO_PATH/uboot_logo/battery_4.bmp $EINK_LOGO_PATH/uboot_logo/battery_5.bmp $EINK_LOGO_PATH/uboot_logo/battery_fail.bmp --poweroff-logo $EINK_LOGO_PATH/uboot_logo/poweroff.bmp --orientation $EBOOK_PANEL_ORIENTATION --output $IMAGE_PATH/logo.img --screen-width $EBOOK_PANEL_WIDTH --screen-height $EBOOK_PANEL_HEIGHT --platform $EBOOK_PANEL_COLOR
    fi
fi

IS_SUPPORT_LOGO_OTA=`get_env_or_build_var BOARD_SUPPORT_LOGO_OTA`
if [ "$IS_SUPPORT_LOGO_OTA" = "true" ]; then
    echo "Logo OTA Support Enable"
    cp -rf $IMAGE_PATH/logo.img ${TARGET_DEVICE_DIR}/ota/logo.img
fi

IS_SUPPORT_WAVEFORM_OTA=`get_env_or_build_var BOARD_SUPPORT_WAVEFORM_OTA`
if [ "$IS_SUPPORT_WAVEFORM_OTA" = "true" ]; then
    echo "Waveform OTA Support Enable"
    cp -rf $IMAGE_PATH/waveform.img ${TARGET_DEVICE_DIR}/ota/waveform.img
fi

chmod a+r -R $IMAGE_PATH/
