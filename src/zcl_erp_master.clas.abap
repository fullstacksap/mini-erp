"! Reads master data, or says plainly what is missing.
CLASS zcl_erp_master DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS customer
      IMPORTING iv_kunnr       TYPE csequence
      RETURNING VALUE(rs_kna1) TYPE zkna1
      RAISING   zcx_erp.
    CLASS-METHODS material
      IMPORTING iv_matnr       TYPE csequence
      RETURNING VALUE(rs_mara) TYPE zmara
      RAISING   zcx_erp.
    CLASS-METHODS gl_account
      IMPORTING iv_saknr       TYPE csequence
      RETURNING VALUE(rs_ska1) TYPE zska1
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_master IMPLEMENTATION.
  METHOD customer.
    DATA lv_kunnr TYPE zkna1-kunnr.

    lv_kunnr = iv_kunnr.
    SELECT SINGLE * FROM zkna1 INTO rs_kna1
      WHERE mandt = sy-mandt AND kunnr = lv_kunnr.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_CUSTOMER'
          iv_text = |There is no customer "{ iv_kunnr }"|.
    ENDIF.
  ENDMETHOD.

  METHOD material.
    DATA lv_matnr TYPE zmara-matnr.

    lv_matnr = iv_matnr.
    SELECT SINGLE * FROM zmara INTO rs_mara
      WHERE mandt = sy-mandt AND matnr = lv_matnr.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_MATERIAL'
          iv_text = |There is no material "{ iv_matnr }"|.
    ENDIF.
  ENDMETHOD.

  METHOD gl_account.
    DATA lv_saknr TYPE zska1-saknr.

    lv_saknr = iv_saknr.
    SELECT SINGLE * FROM zska1 INTO rs_ska1
      WHERE mandt = sy-mandt AND saknr = lv_saknr.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_ACCOUNT'
          iv_text = |There is no GL account "{ iv_saknr }"|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
