#include <linux/module.h>
#include <linux/hid.h>
#include <linux/usb.h>
#include <linux/input.h>
#include <linux/string.h>

static const struct hid_device_id blaze_devices[] = {
    { HID_USB_DEVICE(0x054c, 0x0268) },
    { }
};
MODULE_DEVICE_TABLE(hid, blaze_devices);

static int blaze_probe(struct hid_device *hdev,
                       const struct hid_device_id *id)
{
    int ret;

    hid_info(hdev, "Blaze HID driver attached\n");

    ret = hid_parse(hdev);
    if (ret) {
        hid_err(hdev, "hid_parse failed: %d\n", ret);
        return ret;
    }

    ret = hid_hw_start(hdev, HID_CONNECT_DEFAULT);
    if (ret) {
        hid_err(hdev, "hid_hw_start failed: %d\n", ret);
        return ret;
    }

    hid_info(hdev, "Blaze HID initialized\n");

    return 0;
}

static const u8 *blaze_report_fixup(struct hid_device *hdev, u8 *rdesc,
                                    unsigned int *rsize)
{
    /*
     * Some knock-off USB dongles incorrectly report their button count
	 * as 13 instead of 16 causing three non-functional buttons.
     */
    if (*rsize >= 45 && rdesc[23] == 0x95 && rdesc[24] == 0x0D &&
        rdesc[37] == 0x29 && rdesc[38] == 0x0D &&
        rdesc[43] == 0x95 && rdesc[44] == 0x03) {
        hid_info(hdev, "Fixing up report descriptor button count\n");
        rdesc[24] = 0x10;
        rdesc[38] = 0x10;
        rdesc[44] = 0x00;
    }

    if (*rsize == 184 &&
        rdesc[114] == 0x81 &&
        rdesc[115] == 0x02) {

        hid_info(hdev, "Disabling fake analog axes\n");
        rdesc[115] = 0x03;
    }

    return rdesc;
}

static void blaze_remove(struct hid_device *hdev)
{
    hid_info(hdev, "Blaze HID removed\n");

    hid_hw_stop(hdev);
}


static struct hid_driver blaze_driver = {
    .name         = "blaze_hid",
    .id_table     = blaze_devices,
    .probe        = blaze_probe,
    .remove       = blaze_remove,
    .report_fixup = blaze_report_fixup,
};


module_hid_driver(blaze_driver);


MODULE_LICENSE("GPL");
MODULE_AUTHOR("Alex");
MODULE_DESCRIPTION("Blaze TwinShock HID driver");
