"! What a line of an order costs the customer.
"!
"! Prices and tax rates are valid from a date. The newest one that has
"! started counts, so next year's price can be entered today.
CLASS zcl_erp_pricing DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_price,
             netpr TYPE zvbap-netpr,
             netwr TYPE zvbap-netwr,
             kbetr TYPE zvbap-kbetr,
             mwsbp TYPE zvbap-mwsbp,
           END OF ty_price.

    CLASS-METHODS price
      IMPORTING iv_matnr        TYPE zvbap-matnr
                iv_quantity     TYPE i
                iv_date         TYPE zvbak-audat
      RETURNING VALUE(rs_price) TYPE ty_price
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_pricing IMPLEMENTATION.
  METHOD price.
    DATA lt_price TYPE STANDARD TABLE OF zprice WITH DEFAULT KEY.
    DATA ls_price TYPE zprice.
    DATA lt_tax   TYPE STANDARD TABLE OF ztaxr WITH DEFAULT KEY.
    DATA ls_tax   TYPE ztaxr.

    SELECT * FROM zprice INTO TABLE lt_price
      WHERE mandt = sy-mandt AND matnr = iv_matnr AND datab <= iv_date
      ORDER BY datab DESCENDING.
    READ TABLE lt_price INTO ls_price INDEX 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_PRICE'
          iv_text = |{ iv_matnr } has no price on { iv_date DATE = ISO }|.
    ENDIF.
    SELECT * FROM ztaxr INTO TABLE lt_tax
      WHERE mandt = sy-mandt AND datab <= iv_date
      ORDER BY datab DESCENDING.
    READ TABLE lt_tax INTO ls_tax INDEX 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_TAX_RATE'
          iv_text = |There is no tax rate on { iv_date DATE = ISO }|.
    ENDIF.

    rs_price-netpr = ls_price-kbetr.
    rs_price-netwr = ls_price-kbetr * iv_quantity.
    rs_price-kbetr = ls_tax-kbetr.
    rs_price-mwsbp = zcl_erp_money=>percent_of( iv_amount = rs_price-netwr
                                                iv_rate   = ls_tax-kbetr ).
  ENDMETHOD.
ENDCLASS.
