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

# Include this makefile to support rockit_sonic.
ifeq ($(strip $(BOARD_SUPPORT_SONIC)), true)
PRODUCT_PACKAGES += \
     librockit_sonic\
     librkaudio_effect_howling \
     librkaudio_effect_vocal \
     librkaudio_nn \
     librkaudio_rhythm_effect \
     librkstudio \
     librkstudio_tuning\
     android_karaoke_v0.1 \
     config_howling \
     config_rhythm_player \
     rk3308_vocal_separation_v2_add_dataset

#librkaudio_common
$(shell mkdir -p out/target/product/$(TARGET_PRODUCT)/$(TARGET_COPY_OUT_VENDOR)/lib && cp -rf vendor/rockchip/hardware/interfaces/rockit_sonic/lib/audio_effect/arm/librkaudio_common.so out/target/product/$(TARGET_PRODUCT)/$(TARGET_COPY_OUT_VENDOR)/lib/ )
ifeq ($(strip $(TARGET_ARCH)), arm64)
$(shell mkdir -p out/target/product/$(TARGET_PRODUCT)/$(TARGET_COPY_OUT_VENDOR)/lib64 && cp -rf vendor/rockchip/hardware/interfaces/rockit_sonic/lib/audio_effect/arm64/librkaudio_common.so out/target/product/$(TARGET_PRODUCT)/$(TARGET_COPY_OUT_VENDOR)/lib64/ )
endif
endif
