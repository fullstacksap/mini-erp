"! The steps of the sales cycle, as a person takes them.
"!
"! Every channel comes in here: the OData service today, transactions
"! later. Each method is one business step, and each is remembered with
"! the rows it wrote. Nothing commits: see ZCL_ERP_STORE.
CLASS zcl_erp_process DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS take_order
      IMPORTING is_header       TYPE zcl_erp_order=>ty_header
                it_items        TYPE zcl_erp_order=>ty_items
      RETURNING VALUE(rv_order) TYPE zvbak-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS plan_delivery
      IMPORTING iv_order           TYPE zvbak-vbeln
                iv_partial         TYPE abap_bool OPTIONAL
      RETURNING VALUE(rv_delivery) TYPE zlikp-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS ship
      IMPORTING iv_delivery TYPE zlikp-vbeln
                iv_date     TYPE d OPTIONAL
      RAISING   zcx_erp.
    CLASS-METHODS bill
      IMPORTING iv_delivery       TYPE zlikp-vbeln
                iv_date           TYPE d OPTIONAL
      RETURNING VALUE(rv_invoice) TYPE zvbrk-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS collect
      IMPORTING iv_invoice TYPE zvbrk-vbeln
                iv_date    TYPE d OPTIONAL
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_process IMPLEMENTATION.
  METHOD take_order.
    DATA ls_customer TYPE zkna1.

    zcl_erp_step=>begin( ).
    rv_order = zcl_erp_order=>create( is_header = is_header it_items = it_items ).
    ls_customer = zcl_erp_master=>customer( is_header-kunnr ).
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-order
                          iv_order    = rv_order
                          iv_document = rv_order
                          iv_text     = |{ ls_customer-name1 } orders| ).
  ENDMETHOD.

  METHOD plan_delivery.
    zcl_erp_step=>begin( ).
    rv_delivery = zcl_erp_delivery=>create( iv_order = iv_order iv_partial = iv_partial ).
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-deliver
                          iv_order    = iv_order
                          iv_document = rv_delivery
                          iv_text     = |Delivery { rv_delivery } is planned| ).
  ENDMETHOD.

  METHOD ship.
    DATA ls_likp TYPE zlikp.

    zcl_erp_step=>begin( ).
    zcl_erp_delivery=>post_goods_issue( iv_vbeln = iv_delivery iv_date = iv_date ).
    ls_likp = zcl_erp_delivery=>header( iv_delivery ).
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-ship
                          iv_order    = ls_likp-vgbel
                          iv_document = iv_delivery
                          iv_text     = |The goods of delivery { iv_delivery } leave| ).
  ENDMETHOD.

  METHOD bill.
    DATA ls_vbrk TYPE zvbrk.

    zcl_erp_step=>begin( ).
    rv_invoice = zcl_erp_billing=>create( iv_delivery = iv_delivery iv_date = iv_date ).
    ls_vbrk = zcl_erp_billing=>header( rv_invoice ).
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-bill
                          iv_order    = ls_vbrk-aubel
                          iv_document = rv_invoice
                          iv_text     = |Invoice { rv_invoice } goes out| ).
  ENDMETHOD.

  METHOD collect.
    DATA ls_vbrk TYPE zvbrk.

    zcl_erp_step=>begin( ).
    zcl_erp_payment=>receive( iv_invoice = iv_invoice iv_date = iv_date ).
    ls_vbrk = zcl_erp_billing=>header( iv_invoice ).
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-collect
                          iv_order    = ls_vbrk-aubel
                          iv_document = iv_invoice
                          iv_text     = |Invoice { iv_invoice } is paid| ).
  ENDMETHOD.
ENDCLASS.
