

$(call inherit-product, device/rockchip/common/car/pre_google_car.mk)

$(call inherit-product, device/rockchip/common/car/packages_car.mk)

$(call inherit-product, device/rockchip/common/car/post_google_car.mk)

$(call inherit-product-if-exists, frameworks/base/data/sounds/AllAudio.mk)

# rockchip vehicle mos file
$(call inherit-product, device/rockchip/common/car/rockchip_vehicle_mos.mk)
