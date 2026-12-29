"! Money arithmetic in one place.
"!
"! Rounding is done on whole sen, never on fractions. The open-steamgate
"! runtime computes packed numbers in floating point, so moving 1.255 into a
"! field with two decimals gives 1.25 there and 1.26 on an SAP system. Whole
"! numbers are exact on both.
CLASS zcl_erp_money DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES ty_amount TYPE p LENGTH 8 DECIMALS 2.
    TYPES ty_rate   TYPE p LENGTH 3 DECIMALS 2.

    "! iv_rate percent of iv_amount, rounded half away from zero.
    CLASS-METHODS percent_of
      IMPORTING iv_amount        TYPE ty_amount
                iv_rate          TYPE ty_rate
      RETURNING VALUE(rv_result) TYPE ty_amount.

    "! The part of an amount that falls to iv_part out of iv_whole units.
    CLASS-METHODS share_of
      IMPORTING iv_amount        TYPE ty_amount
                iv_part          TYPE i
                iv_whole         TYPE i
      RETURNING VALUE(rv_result) TYPE ty_amount.
  PRIVATE SECTION.
    TYPES ty_whole TYPE p LENGTH 16 DECIMALS 0.

    "! iv_dividend / iv_divisor as a whole number, half away from zero.
    "! The divisor must be positive.
    CLASS-METHODS divide_rounded
      IMPORTING iv_dividend      TYPE ty_whole
                iv_divisor       TYPE i
      RETURNING VALUE(rv_result) TYPE ty_whole.
ENDCLASS.

CLASS zcl_erp_money IMPLEMENTATION.
  METHOD percent_of.
    DATA lv_sen          TYPE ty_whole.
    DATA lv_basis_points TYPE ty_whole.
    DATA lv_product      TYPE ty_whole.

    lv_sen = iv_amount * 100.
    lv_basis_points = iv_rate * 100.
    lv_product = lv_sen * lv_basis_points.
    lv_sen = divide_rounded( iv_dividend = lv_product
                             iv_divisor  = 10000 ).
    rv_result = lv_sen / 100.
  ENDMETHOD.

  METHOD share_of.
    DATA lv_sen     TYPE ty_whole.
    DATA lv_product TYPE ty_whole.

    lv_sen = iv_amount * 100.
    lv_product = lv_sen * iv_part.
    lv_sen = divide_rounded( iv_dividend = lv_product
                             iv_divisor  = iv_whole ).
    rv_result = lv_sen / 100.
  ENDMETHOD.

  METHOD divide_rounded.
    DATA lv_positive TYPE ty_whole.
    DATA lv_double   TYPE ty_whole.

    lv_positive = abs( iv_dividend ).
    lv_double = lv_positive * 2 + iv_divisor.
    rv_result = lv_double DIV ( iv_divisor * 2 ).
    IF iv_dividend < 0.
      rv_result = 0 - rv_result.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
