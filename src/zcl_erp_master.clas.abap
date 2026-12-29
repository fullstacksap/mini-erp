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

    "! The account a business event posts to, such as SALES or COGS. The
    "! process classes name the event, ZT030 names the account.
    CLASS-METHODS account_for
      IMPORTING iv_event        TYPE zt030-ktosl
      RETURNING VALUE(rv_saknr) TYPE zska1-saknr
      RAISING   zcx_erp.
    "! Today, asked anew each time. A server that runs past midnight would
    "! otherwise go on posting to the day it was started.
    CLASS-METHODS today
      RETURNING VALUE(rv_date) TYPE d.
    CLASS-METHODS currency
      RETURNING VALUE(rv_waers) TYPE zt001-waers
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_master IMPLEMENTATION.
  METHOD customer.
    DATA lv_kunnr TYPE zkna1-kunnr.

    IF iv_kunnr IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_CUSTOMER'
          iv_text = 'Choose a customer'.
    ENDIF.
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

    IF iv_matnr IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_MATERIAL'
          iv_text = 'Choose a material'.
    ENDIF.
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

  METHOD account_for.
    SELECT SINGLE saknr FROM zt030 INTO rv_saknr
      WHERE mandt = sy-mandt AND ktosl = iv_event.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_ACCOUNT_FOR_EVENT'
          iv_text = |No GL account is assigned to { iv_event }|.
    ENDIF.
  ENDMETHOD.

  METHOD currency.
    SELECT SINGLE waers FROM zt001 INTO rv_waers WHERE mandt = sy-mandt.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_COMPANY'
          iv_text = 'The company is not set up'.
    ENDIF.
  ENDMETHOD.

  METHOD today.
    GET TIME.
    rv_date = sy-datum.
  ENDMETHOD.
ENDCLASS.
