#
# Copyright 2021 Rockchip Limited
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# Flash Lock Status reporting,
# GTS: com.google.android.gts.persistentdata.
# PersistentDataHostTest#testTestGetFlashLockState
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.oem_unlock_supported=1

ifeq ($(PRODUCT_BUILDING_GRF), true)
BUILD_WITH_GOOGLE_FRP := true
BUILD_WITH_GOOGLE_MARKET := true
endif

# For FRP
ifeq ($(strip $(BUILD_WITH_GOOGLE_FRP)), true)
  PRODUCT_PROPERTY_OVERRIDES += \
    ro.frp.pst=/dev/block/by-name/frp
endif

# Add for function frp
ifeq ($(strip $(BUILD_WITH_GOOGLE_MARKET)), true)
# RKP service
$(call inherit-product, hardware/rockchip/keymaster4/rockchip_rkp_service/rockchip_rkp_service.mk)

# RKPD
PRODUCT_PRODUCT_PROPERTIES += \
    remote_provisioning.enable_rkpd=true \
    remote_provisioning.hostname=remoteprovisioning.googleapis.com

  ifeq (,$(strip $(wildcard vendor/widevine)))
    $(error Missing Widevine repository! \
    Please refer to RKDocs/android/Rockchip_User_Guide_Android_GMS_Configuration_CN.pdf integrate vendor/widevine)
  endif

  ifeq ($(strip $(TARGET_BUILD_VARIANT)), user)
    ifneq ($(strip $(BUILD_WITH_GOOGLE_GMS_EXPRESS)),true)
      $(warning ****************************************)
      $(error Please note that all your apps MUST be able to get permissions, Otherwise android cannot boot!)
      $(warning After confirming your apps, please remove the above error line!)
      $(warning ****************************************)
    endif
    # Enforce privapp-permissions whitelist only for user build.
    PRODUCT_PROPERTY_OVERRIDES += \
      ro.control_privapp_permissions=enforce
  endif
  $(warning Please set client id with your own MADA ID!)
  TARGET_SYSTEM_PROP += vendor/rockchip/common/gms/gms.prop
  TMP_GMS_VAR := gms
  TMP_MAINLINE_VAR := mainline_modules
  ifeq ($(strip $(BUILD_WITH_GO_OPT)),true)
    # 2G A Go
    TMP_GMS_VAR := $(TMP_GMS_VAR)_go_2gb
    # Mainline partner build config - low RAM
    TMP_MAINLINE_VAR := $(TMP_MAINLINE_VAR)_low_ram
    MAINLINE_COMPRESS_APEX_ALL := false
  endif
  ifeq ($(strip $(BUILD_WITH_EEA)),true)
    BUILD_WITH_GOOGLE_MARKET_ALL := true
    TMP_GMS_VAR := $(TMP_GMS_VAR)_eea_$(BUILD_WITH_EEA_TYPE)
  endif
  ifneq ($(strip $(BUILD_WITH_GOOGLE_MARKET_ALL)), true)
    TMP_GMS_VAR := $(TMP_GMS_VAR)-mandatory
  endif # BUILD_WITH_GOOGLE_MARKET_ALL
  ifeq ($(DEVICE_IS_64BIT_ONLY), true)
    TMP_GMS_VAR := $(TMP_GMS_VAR)_64bit_only
  endif
  PRODUCT_PACKAGE_OVERLAYS += vendor/rockchip/common/gms/gms_overlay
ifneq ($(PRODUCT_BUILDING_GRF), true)
  $(call inherit-product, vendor/partner_gms/products/$(TMP_GMS_VAR).mk)
  $(call inherit-product, vendor/partner_modules/build/$(TMP_MAINLINE_VAR).mk)
endif
  # add this for zerotouch warpper.
  #$(call inherit-product, vendor/rockchip/common/gms/zerotouch.mk)
  $(call inherit-product, vendor/rockchip/common/gms/gms.mk)
endif

#GOOGLE EXPRESS PLUS CONFIGURATION
ifeq ($(strip $(BUILD_WITH_GOOGLE_GMS_EXPRESS)),true)
PRODUCT_COPY_FILES += \
    vendor/rockchip/common/gms-express.xml:system/etc/sysconfig/gms-express.xml

$(call inherit-product, vendor/partner_gms/express/express_plus_configs.mk)
endif

# GTVS
ifeq ($(strip $(PRODUCT_USE_PREBUILT_GTVS)), yes)
ifeq ($(TARGET_BOARD_PLATFORM_PRODUCT),box)
  $(call inherit-product-if-exists, vendor/google_gtvs/products/gtvs_mini.mk)
else
  $(call inherit-product-if-exists, vendor/google_gtvs/products/gtvs.mk)
endif
  $(call inherit-product-if-exists, vendor/google_gtvs/products/mainline_modules_atv.mk)
  $(call inherit-product-if-exists, vendor/widevine/widevine.mk)
endif

ifneq ($(filter true yes, $(BUILD_WITH_GOOGLE_MARKET) $(PRODUCT_USE_PREBUILT_GTVS)),)
  PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.software.opengles.deqp.level-2022-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.opengles.deqp.level-2022-03-01.xml
  ifeq ($(strip $(TARGET_ARCH)), arm64)
    ifneq ($(strip $(BUILD_WITH_GO_OPT)), true)
      ifeq ($(strip $(TARGET_BOARD_PLATFORM)), rk3399)
        # for swiftshader, vulkan v1.1 test.
        PRODUCT_PACKAGES += \
          vulkan.pastel
        PRODUCT_PROPERTY_OVERRIDES += \
          ro.hardware.vulkan=pastel
      endif

      PRODUCT_PROPERTY_OVERRIDES += \
        ro.cpuvulkan.version=4202496

      PRODUCT_COPY_FILES += \
        frameworks/native/data/etc/android.hardware.vulkan.version-1_1.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.version-1_1.xml \
        frameworks/native/data/etc/android.hardware.vulkan.level-0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.level-0.xml \
        frameworks/native/data/etc/android.hardware.vulkan.compute-0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.compute-0.xml \
        frameworks/native/data/etc/android.software.vulkan.deqp.level-2023-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.vulkan.deqp.level.xml
    endif
  endif
endif

ifdef BOARD_SHIPPING_API_LEVEL
ifeq ($(call math_gt_or_eq,$(BOARD_SHIPPING_API_LEVEL),34),true)
  PRODUCT_COPY_FILES += \
        frameworks/native/data/etc/android.software.telecom.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.telecom.xml \
        frameworks/native/data/etc/android.software.credentials.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.credentials.xml
endif
endif


