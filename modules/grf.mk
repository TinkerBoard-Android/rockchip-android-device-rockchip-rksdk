#
# Copyright 2025 Rockchip Limited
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

$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_vendor.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/default_art_config.mk)

TARGET_SKIP_OTA_PACKAGE := true
TARGET_SKIP_OTATOOLS_PACKAGE := true

# Additional settings used in GRF+SSI firmware
PRODUCT_VENDOR_PROPERTIES += \
    ro.apex.updatable=true \
    ro.carrier?=unknown \
    ro.config.alarm_alert?=Alarm_Classic.ogg \
    ro.config.notification_sound?=OnTheHunt.ogg \
    ro.config.ringtone?=Ring_Synth_04.ogg \
    ro.logd.size.stats=64K \
    ro.zygote?=zygote32 \
    log.tag.stats_log=I

# Base system for dist packages
PRODUCT_PACKAGES += \
    fs_config_dirs_system \
    fs_config_files_system \
    group_system \
    selinux_policy_system \
    fs_config_dirs_system_ext \
    fs_config_files_system_ext \
    group_system_ext \
    selinux_policy_system_ext \
    fs_config_dirs_product \
    fs_config_files_product \
    group_product \
    selinux_policy_product \
    init.environ.rc

PRODUCT_PACKAGES += \
    product_sepolicy_and_mapping.sha256 \
    precompiled_sepolicy.product_sepolicy_and_mapping.sha256

# Generate RockchipOverlayFrameworkRes_***.apk for GRF+SSI firmware
PRODUCT_PACKAGES += \
    RockchipOverlayFrameworkRes_common \
    RockchipOverlayFrameworkRes_$(TARGET_BOARD_PLATFORM)
ifeq ($(strip $(BUILD_WITH_GO_OPT)), true)
    PRODUCT_PACKAGES += \
        RockchipOverlayFrameworkRes_common_go
endif
