#ifndef TINOC_BOOK_NATIVE_HELPER_H
#define TINOC_BOOK_NATIVE_HELPER_H

struct NativeBox {
    int width;
    int height;
};

static inline int native_box_area(struct NativeBox b) {
    return b.width * b.height;
}

#endif
