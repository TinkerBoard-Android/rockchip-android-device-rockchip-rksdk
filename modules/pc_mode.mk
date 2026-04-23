#
# Copyright 2025 Rockchip Electronics S.LSI Co. LTD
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
    device/rockchip/common/pc_mode/pc_mode_enter.png:vendor/media/pc_mode_enter.png

PRODUCT_COPY_FILES += \
    device/rockchip/common/pc_mode/pc_mode_exit.png:vendor/media/pc_mode_exit.png

PRODUCT_COPY_FILES += \
    device/rockchip/common/pc_mode/android.software.freeform_window_management.xml:vendor/etc/permissions/android.software.freeform_window_management.xml

PRODUCT_VENDOR_PROPERTIES += ro.rk.pc_mode=true
