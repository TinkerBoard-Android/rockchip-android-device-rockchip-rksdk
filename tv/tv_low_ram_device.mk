ifneq ($(filter atv box, $(strip $(TARGET_BOARD_PLATFORM_PRODUCT))), )
PRODUCT_PROPERTY_OVERRIDES += \
    ro.mem_optimise.enable=true \
    ro.config.low_ram=true \
    ro.lmk.low=1001 \
    ro.lmk.medium=800 \
    ro.lmk.critical=0 \
    ro.lmk.critical_upgrade=true \
    ro.lmk.upgrade_pressure=40 \
    ro.lmk.downgrade_pressure=60 \
    ro.lmk.kill_heaviest_task=false \
    ro.lmk.use_psi=true \
    ro.lmk.use_minfree_levels=false \
    ro.lmk.thrashing_limit=70 \
    ro.lmk.psi_partial_stall_ms=200 \
    ro.lmk.thrashing_limit_decay=50 \
    ro.statsd.enable=true \
    pm.dexopt.downgrade_after_inactive_days=30 \
    pm.dexopt.shared=quicken \
    persist.traced.enable=1 \
    dalvik.vm.madvise-random=true \
    ro.config.per_app_memcg=false \
    ro.sys.minfreeAbsKbytes=65536 \
    ro.sys.extraFreeKbytes=65536

# Limit persistent logs to 10MB
PRODUCT_PRODUCT_PROPERTIES += \
     logd.logpersistd=logcatd \
     logd.logpersistd.size=5 \
     logd.logpersistd.rotate_kbytes=2048

# atv low mem default config
$(call inherit-product-if-exists, device/google/atv/products/atv_lowram_defaults.mk)

PRODUCT_COPY_FILES += \
    device/rockchip/common/lowmem_package_filter.xml:system/etc/lowmem_package_filter.xml
PRODUCT_ART_TARGET_INCLUDE_DEBUG_BUILD := false
PRODUCT_SYSTEM_SERVER_COMPILER_FILTER := speed-profile
PRODUCT_ALWAYS_PREOPT_EXTRACTED_APK := true
PRODUCT_USE_PROFILE_FOR_BOOT_IMAGE := true
PRODUCT_DEX_PREOPT_BOOT_IMAGE_PROFILE_LOCATION := frameworks/base/config/boot-image-profile.txt
#PRODUCT_PACKAGES += InProcessNetworkStack
PRODUCT_MINIMIZE_JAVA_DEBUG_INFO := true
ifneq ($(strip $(PRODUCT_USE_PREBUILT_GTVS)), yes)
PRODUCT_SUPPORTS_CAMERA := true
endif
MALLOC_SVELTE := false
endif
