#
# Copyright 2024 Rockchip Electronics S.LSI Co. LTD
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

PRODUCT_COPY_FILES += \
    device/rockchip/common/permissions/rockchip.software.ai.xml:system/etc/permissions/rockchip.software.ai.xml

PRODUCT_PACKAGES += \
    RkAiLauncher \
    RkAiService


# SR and MEMC
BOARD_USES_LIBSVEP_SR := true
BOARD_USES_LIBSVEP_MEMC := true

# RkAuth
PRODUCT_PACKAGES += \
    RkAuth
PRODUCT_PROPERTY_OVERRIDES += \
    vendor.svep.json_path=/vendor/etc/rkauth_config.json \
    sys.svep.json_path=/system/etc/rkauth_config.json
