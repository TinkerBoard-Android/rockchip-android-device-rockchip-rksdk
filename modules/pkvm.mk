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

PRODUCT_BUILD_PVMFW_IMAGE := true

BOARD_BOOTCONFIG += \
    androidboot.hypervisor.protected_vm.supported=0 \
    androidboot.hypervisor.vm.supported=1 \
    androidboot.hypervisor.version=1.0.0

ifneq ($(PRODUCT_BUILDING_GRF), true)
# pKVM bundle
$(call inherit-product, packages/modules/Virtualization/apex/product_packages.mk)
endif

PRODUCT_PACKAGES += soc_com.android.virt.xml
ifneq ($(BOARD_AVB_ENABLE), true)
$(error pKVM required gki and avb (BOARD_AVB_ENABLE))
endif
