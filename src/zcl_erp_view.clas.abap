"! What a person wants to see, put together from the tables.
"!
"! Read only. The names are the ones the OData service uses, so a screen,
"! a transaction and a test all speak of the same things.
CLASS zcl_erp_view DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! What an order is waiting for. An order is as far as its slowest part.
    CONSTANTS: BEGIN OF c_next,
                 deliver TYPE string VALUE 'DELIVER',
                 ship    TYPE string VALUE 'SHIP',
                 bill    TYPE string VALUE 'BILL',
                 collect TYPE string VALUE 'COLLECT',
                 done    TYPE string VALUE 'DONE',
               END OF c_next.

    TYPES: BEGIN OF ty_customer,
             customer   TYPE zkna1-kunnr,
             name       TYPE zkna1-name1,
             city       TYPE zkna1-ort01,
             openamount TYPE zbseg-dmbtr,
             currency   TYPE zt001-waers,
           END OF ty_customer.
    TYPES: BEGIN OF ty_material,
             material    TYPE zmara-matnr,
             description TYPE zmara-maktx,
             unit        TYPE zmara-meins,
             stock       TYPE i,
             available   TYPE i,
             stockvalue  TYPE zmbew-salk3,
             price       TYPE zprice-kbetr,
             currency    TYPE zt001-waers,
           END OF ty_material.
    TYPES: BEGIN OF ty_order,
             salesorder   TYPE zvbak-vbeln,
             orderdate    TYPE zvbak-audat,
             customer     TYPE zvbak-kunnr,
             customername TYPE zkna1-name1,
             netamount    TYPE zvbak-netwr,
             taxamount    TYPE zvbak-mwsbp,
             grossamount  TYPE zvbak-netwr,
             currency     TYPE zvbak-waers,
             nextstep     TYPE c LENGTH 10,
             nextsteptext TYPE c LENGTH 30,
           END OF ty_order.
    TYPES: BEGIN OF ty_order_item,
             salesorder   TYPE zvbap-vbeln,
             item         TYPE zvbap-posnr,
             material     TYPE zvbap-matnr,
             description  TYPE zmara-maktx,
             quantity     TYPE i,
             openquantity TYPE i,
             unit         TYPE zvbap-meins,
             netprice     TYPE zvbap-netpr,
             netamount    TYPE zvbap-netwr,
             taxrate      TYPE zvbap-kbetr,
             taxamount    TYPE zvbap-mwsbp,
             currency     TYPE zvbak-waers,
           END OF ty_order_item.
    TYPES: BEGIN OF ty_delivery,
             delivery         TYPE zlikp-vbeln,
             salesorder       TYPE zlikp-vgbel,
             customer         TYPE zlikp-kunnr,
             customername     TYPE zkna1-name1,
             deliverydate     TYPE zlikp-lfdat,
             goodsissuedate   TYPE zlikp-wadat,
             materialdocument TYPE zlikp-mblnr,
             invoice          TYPE zvbrk-vbeln,
             quantity         TYPE i,
             nextstep         TYPE c LENGTH 10,
             nextsteptext     TYPE c LENGTH 30,
           END OF ty_delivery.
    TYPES: BEGIN OF ty_delivery_item,
             delivery    TYPE zlips-vbeln,
             item        TYPE zlips-posnr,
             orderitem   TYPE zlips-vgpos,
             material    TYPE zlips-matnr,
             description TYPE zmara-maktx,
             quantity    TYPE i,
           END OF ty_delivery_item.
    TYPES: BEGIN OF ty_invoice,
             invoice      TYPE zvbrk-vbeln,
             delivery     TYPE zvbrk-vgbel,
             salesorder   TYPE zvbrk-aubel,
             customer     TYPE zvbrk-kunrg,
             customername TYPE zkna1-name1,
             invoicedate  TYPE zvbrk-fkdat,
             netamount    TYPE zvbrk-netwr,
             taxamount    TYPE zvbrk-mwsbk,
             grossamount  TYPE zvbrk-netwr,
             openamount   TYPE zvbrk-netwr,
             currency     TYPE zvbrk-waers,
             journalentry TYPE zvbrk-belnr,
             payment      TYPE zbseg-augbl,
             paymentdate  TYPE zbseg-augdt,
             nextstep     TYPE c LENGTH 10,
             nextsteptext TYPE c LENGTH 30,
           END OF ty_invoice.
    TYPES: BEGIN OF ty_journal,
             journalentry TYPE zbkpf-belnr,
             entrytype    TYPE zbkpf-blart,
             postingdate  TYPE zbkpf-budat,
             text         TYPE zbkpf-bktxt,
             sourcetype   TYPE zbkpf-awtyp,
             source       TYPE zbkpf-awkey,
             amount       TYPE zbseg-dmbtr,
             currency     TYPE zbkpf-waers,
           END OF ty_journal.
    TYPES: BEGIN OF ty_journal_item,
             journalentry TYPE zbseg-belnr,
             item         TYPE zbseg-buzei,
             account      TYPE zbseg-saknr,
             accountname  TYPE zska1-txt50,
             debit        TYPE zbseg-dmbtr,
             credit       TYPE zbseg-dmbtr,
             customer     TYPE zbseg-kunnr,
             clearedby    TYPE zbseg-augbl,
             currency     TYPE zbkpf-waers,
           END OF ty_journal_item.
    TYPES: BEGIN OF ty_account,
             account     TYPE zska1-saknr,
             name        TYPE zska1-txt50,
             accounttype TYPE zska1-ktoks,
             debit       TYPE zbseg-dmbtr,
             credit      TYPE zbseg-dmbtr,
             currency    TYPE zt001-waers,
           END OF ty_account.
    TYPES: BEGIN OF ty_step,
             step       TYPE zstep-stepid,
             steptype   TYPE zstep-steptype,
             salesorder TYPE zstep-vbeln,
             document   TYPE zstep-document,
             text       TYPE zstep-text,
             stepdate   TYPE zstep-erdat,
             steptime   TYPE c LENGTH 8,
           END OF ty_step.
    TYPES: BEGIN OF ty_change,
             step      TYPE zstepr-stepid,
             sequence  TYPE zstepr-seqnr,
             rownumber TYPE i,
             tablename TYPE zstepr-tabname,
             tabletext TYPE zgloss-text,
             saptable  TYPE zgloss-sapname,
             operation TYPE zstepr-rowchg,
             fieldname TYPE zstepr-fieldname,
             fieldtext TYPE zgloss-text,
             iskey     TYPE abap_bool,
             oldvalue  TYPE zstepr-valold,
             newvalue  TYPE zstepr-valnew,
           END OF ty_change.
    TYPES ty_steps TYPE STANDARD TABLE OF ty_step WITH DEFAULT KEY.
    TYPES ty_changes TYPE STANDARD TABLE OF ty_change WITH DEFAULT KEY.
    TYPES ty_customers TYPE STANDARD TABLE OF ty_customer WITH DEFAULT KEY.
    TYPES ty_materials TYPE STANDARD TABLE OF ty_material WITH DEFAULT KEY.
    TYPES ty_orders TYPE STANDARD TABLE OF ty_order WITH DEFAULT KEY.
    TYPES ty_order_items TYPE STANDARD TABLE OF ty_order_item WITH DEFAULT KEY.
    TYPES ty_deliveries TYPE STANDARD TABLE OF ty_delivery WITH DEFAULT KEY.
    TYPES ty_delivery_items TYPE STANDARD TABLE OF ty_delivery_item WITH DEFAULT KEY.
    TYPES ty_invoices TYPE STANDARD TABLE OF ty_invoice WITH DEFAULT KEY.
    TYPES ty_journals TYPE STANDARD TABLE OF ty_journal WITH DEFAULT KEY.
    TYPES ty_journal_items TYPE STANDARD TABLE OF ty_journal_item WITH DEFAULT KEY.
    TYPES ty_accounts TYPE STANDARD TABLE OF ty_account WITH DEFAULT KEY.

    CLASS-METHODS customers
      RETURNING VALUE(rt_customers) TYPE ty_customers
      RAISING   zcx_erp.
    CLASS-METHODS materials
      RETURNING VALUE(rt_materials) TYPE ty_materials
      RAISING   zcx_erp.
    CLASS-METHODS orders
      RETURNING VALUE(rt_orders) TYPE ty_orders
      RAISING   zcx_erp.
    CLASS-METHODS order_items
      RETURNING VALUE(rt_items) TYPE ty_order_items
      RAISING   zcx_erp.
    CLASS-METHODS deliveries
      RETURNING VALUE(rt_deliveries) TYPE ty_deliveries
      RAISING   zcx_erp.
    CLASS-METHODS delivery_items
      RETURNING VALUE(rt_items) TYPE ty_delivery_items
      RAISING   zcx_erp.
    CLASS-METHODS invoices
      RETURNING VALUE(rt_invoices) TYPE ty_invoices
      RAISING   zcx_erp.
    CLASS-METHODS journal
      RETURNING VALUE(rt_journal) TYPE ty_journals.
    CLASS-METHODS journal_items
      RETURNING VALUE(rt_items) TYPE ty_journal_items
      RAISING   zcx_erp.
    CLASS-METHODS accounts
      RETURNING VALUE(rt_accounts) TYPE ty_accounts
      RAISING   zcx_erp.
    CLASS-METHODS steps
      RETURNING VALUE(rt_steps) TYPE ty_steps.
    CLASS-METHODS changes
      RETURNING VALUE(rt_changes) TYPE ty_changes.
  PRIVATE SECTION.
    CLASS-METHODS next_step_text
      IMPORTING iv_next        TYPE csequence
      RETURNING VALUE(rv_text) TYPE string.
    CLASS-METHODS next_step_of_order
      IMPORTING iv_order       TYPE zvbak-vbeln
                it_items       TYPE ty_order_items
                it_deliveries  TYPE ty_deliveries
                it_invoices    TYPE ty_invoices
      RETURNING VALUE(rv_next) TYPE string.
ENDCLASS.

CLASS zcl_erp_view IMPLEMENTATION.
  METHOD next_step_text.
    CASE iv_next.
      WHEN c_next-deliver.
        rv_text = 'To deliver'.
      WHEN c_next-ship.
        rv_text = 'To ship'.
      WHEN c_next-bill.
        rv_text = 'To bill'.
      WHEN c_next-collect.
        rv_text = 'To collect'.
      WHEN OTHERS.
        rv_text = 'Complete'.
    ENDCASE.
  ENDMETHOD.

  METHOD customers.
    DATA lt_kna1     TYPE STANDARD TABLE OF zkna1 WITH DEFAULT KEY.
    DATA ls_kna1     TYPE zkna1.
    DATA lt_invoice  TYPE ty_invoices.
    DATA ls_invoice  TYPE ty_invoice.
    DATA ls_customer TYPE ty_customer.

    lt_invoice = invoices( ).
    SELECT * FROM zkna1 INTO TABLE lt_kna1 WHERE mandt = sy-mandt ORDER BY kunnr.
    LOOP AT lt_kna1 INTO ls_kna1.
      CLEAR ls_customer.
      ls_customer-customer = ls_kna1-kunnr.
      ls_customer-name = ls_kna1-name1.
      ls_customer-city = ls_kna1-ort01.
      ls_customer-currency = zcl_erp_master=>currency( ).
      LOOP AT lt_invoice INTO ls_invoice WHERE customer = ls_kna1-kunnr.
        ls_customer-openamount = ls_customer-openamount + ls_invoice-openamount.
      ENDLOOP.
      APPEND ls_customer TO rt_customers.
    ENDLOOP.
  ENDMETHOD.

  METHOD materials.
    DATA lt_mara     TYPE STANDARD TABLE OF zmara WITH DEFAULT KEY.
    DATA ls_mara     TYPE zmara.
    DATA ls_material TYPE ty_material.
    DATA ls_price    TYPE zcl_erp_pricing=>ty_price.

    SELECT * FROM zmara INTO TABLE lt_mara WHERE mandt = sy-mandt ORDER BY matnr.
    LOOP AT lt_mara INTO ls_mara.
      CLEAR ls_material.
      ls_material-material = ls_mara-matnr.
      ls_material-description = ls_mara-maktx.
      ls_material-unit = ls_mara-meins.
      ls_material-stock = zcl_erp_stock=>quantity( ls_mara-matnr ).
      ls_material-available = zcl_erp_delivery=>available( ls_mara-matnr ).
      ls_material-stockvalue = zcl_erp_stock=>value( ls_mara-matnr ).
      ls_material-currency = zcl_erp_master=>currency( ).
      ls_price = zcl_erp_pricing=>price( iv_matnr    = ls_mara-matnr
                                         iv_quantity = 1
                                         iv_date     = zcl_erp_master=>today( ) ).
      ls_material-price = ls_price-netpr.
      APPEND ls_material TO rt_materials.
    ENDLOOP.
  ENDMETHOD.

  METHOD orders.
    DATA lt_vbak       TYPE STANDARD TABLE OF zvbak WITH DEFAULT KEY.
    DATA ls_vbak       TYPE zvbak.
    DATA ls_kna1       TYPE zkna1.
    DATA ls_order      TYPE ty_order.
    DATA lt_items      TYPE ty_order_items.
    DATA lt_deliveries TYPE ty_deliveries.
    DATA lt_invoices   TYPE ty_invoices.

    lt_items = order_items( ).
    lt_deliveries = deliveries( ).
    lt_invoices = invoices( ).
    SELECT * FROM zvbak INTO TABLE lt_vbak
      WHERE mandt = sy-mandt ORDER BY vbeln DESCENDING.
    LOOP AT lt_vbak INTO ls_vbak.
      CLEAR ls_order.
      ls_kna1 = zcl_erp_master=>customer( ls_vbak-kunnr ).
      ls_order-salesorder = ls_vbak-vbeln.
      ls_order-orderdate = ls_vbak-audat.
      ls_order-customer = ls_vbak-kunnr.
      ls_order-customername = ls_kna1-name1.
      ls_order-netamount = ls_vbak-netwr.
      ls_order-taxamount = ls_vbak-mwsbp.
      ls_order-grossamount = ls_vbak-netwr + ls_vbak-mwsbp.
      ls_order-currency = ls_vbak-waers.
      ls_order-nextstep = next_step_of_order( iv_order      = ls_vbak-vbeln
                                              it_items      = lt_items
                                              it_deliveries = lt_deliveries
                                              it_invoices   = lt_invoices ).
      ls_order-nextsteptext = next_step_text( ls_order-nextstep ).
      APPEND ls_order TO rt_orders.
    ENDLOOP.
  ENDMETHOD.

  METHOD next_step_of_order.
    LOOP AT it_items TRANSPORTING NO FIELDS WHERE salesorder = iv_order AND openquantity > 0.
      rv_next = c_next-deliver.
      RETURN.
    ENDLOOP.
    LOOP AT it_deliveries TRANSPORTING NO FIELDS WHERE salesorder = iv_order AND nextstep = c_next-ship.
      rv_next = c_next-ship.
      RETURN.
    ENDLOOP.
    LOOP AT it_deliveries TRANSPORTING NO FIELDS WHERE salesorder = iv_order AND nextstep = c_next-bill.
      rv_next = c_next-bill.
      RETURN.
    ENDLOOP.
    LOOP AT it_invoices TRANSPORTING NO FIELDS WHERE salesorder = iv_order AND nextstep = c_next-collect.
      rv_next = c_next-collect.
      RETURN.
    ENDLOOP.
    rv_next = c_next-done.
  ENDMETHOD.

  METHOD order_items.
    DATA lt_vbap TYPE zcl_erp_order=>ty_vbap.
    DATA ls_vbap TYPE zvbap.
    DATA ls_mara TYPE zmara.
    DATA ls_item TYPE ty_order_item.

    SELECT * FROM zvbap INTO TABLE lt_vbap
      WHERE mandt = sy-mandt ORDER BY vbeln posnr.
    LOOP AT lt_vbap INTO ls_vbap.
      ls_mara = zcl_erp_master=>material( ls_vbap-matnr ).
      CLEAR ls_item.
      ls_item-salesorder = ls_vbap-vbeln.
      ls_item-item = ls_vbap-posnr.
      ls_item-material = ls_vbap-matnr.
      ls_item-description = ls_mara-maktx.
      ls_item-quantity = ls_vbap-kwmeng.
      ls_item-openquantity = zcl_erp_delivery=>open_quantity( ls_vbap ).
      ls_item-unit = ls_vbap-meins.
      ls_item-netprice = ls_vbap-netpr.
      ls_item-netamount = ls_vbap-netwr.
      ls_item-taxrate = ls_vbap-kbetr.
      ls_item-taxamount = ls_vbap-mwsbp.
      ls_item-currency = zcl_erp_master=>currency( ).
      APPEND ls_item TO rt_items.
    ENDLOOP.
  ENDMETHOD.

  METHOD deliveries.
    DATA lt_likp     TYPE STANDARD TABLE OF zlikp WITH DEFAULT KEY.
    DATA ls_likp     TYPE zlikp.
    DATA lt_lips     TYPE zcl_erp_delivery=>ty_lips.
    DATA ls_lips     TYPE zlips.
    DATA ls_kna1     TYPE zkna1.
    DATA ls_delivery TYPE ty_delivery.

    SELECT * FROM zlikp INTO TABLE lt_likp
      WHERE mandt = sy-mandt ORDER BY vbeln DESCENDING.
    LOOP AT lt_likp INTO ls_likp.
      CLEAR ls_delivery.
      ls_kna1 = zcl_erp_master=>customer( ls_likp-kunnr ).
      ls_delivery-delivery = ls_likp-vbeln.
      ls_delivery-salesorder = ls_likp-vgbel.
      ls_delivery-customer = ls_likp-kunnr.
      ls_delivery-customername = ls_kna1-name1.
      ls_delivery-deliverydate = ls_likp-lfdat.
      ls_delivery-goodsissuedate = ls_likp-wadat.
      ls_delivery-materialdocument = ls_likp-mblnr.
      SELECT SINGLE vbeln FROM zvbrk INTO ls_delivery-invoice
        WHERE mandt = sy-mandt AND vgbel = ls_likp-vbeln.
      lt_lips = zcl_erp_delivery=>items( ls_likp-vbeln ).
      LOOP AT lt_lips INTO ls_lips.
        ls_delivery-quantity = ls_delivery-quantity + ls_lips-lfimg.
      ENDLOOP.
      IF ls_likp-wbstk <> zcl_erp_delivery=>c_status-issued.
        ls_delivery-nextstep = c_next-ship.
      ELSEIF ls_delivery-invoice IS INITIAL.
        ls_delivery-nextstep = c_next-bill.
      ELSE.
        ls_delivery-nextstep = c_next-done.
      ENDIF.
      ls_delivery-nextsteptext = next_step_text( ls_delivery-nextstep ).
      APPEND ls_delivery TO rt_deliveries.
    ENDLOOP.
  ENDMETHOD.

  METHOD delivery_items.
    DATA lt_lips TYPE zcl_erp_delivery=>ty_lips.
    DATA ls_lips TYPE zlips.
    DATA ls_mara TYPE zmara.
    DATA ls_item TYPE ty_delivery_item.

    SELECT * FROM zlips INTO TABLE lt_lips
      WHERE mandt = sy-mandt ORDER BY vbeln posnr.
    LOOP AT lt_lips INTO ls_lips.
      ls_mara = zcl_erp_master=>material( ls_lips-matnr ).
      ls_item-delivery = ls_lips-vbeln.
      ls_item-item = ls_lips-posnr.
      ls_item-orderitem = ls_lips-vgpos.
      ls_item-material = ls_lips-matnr.
      ls_item-description = ls_mara-maktx.
      ls_item-quantity = ls_lips-lfimg.
      APPEND ls_item TO rt_items.
    ENDLOOP.
  ENDMETHOD.

  METHOD invoices.
    DATA lt_vbrk    TYPE STANDARD TABLE OF zvbrk WITH DEFAULT KEY.
    DATA ls_vbrk    TYPE zvbrk.
    DATA ls_bseg    TYPE zbseg.
    DATA ls_kna1    TYPE zkna1.
    DATA ls_invoice TYPE ty_invoice.

    SELECT * FROM zvbrk INTO TABLE lt_vbrk
      WHERE mandt = sy-mandt ORDER BY vbeln DESCENDING.
    LOOP AT lt_vbrk INTO ls_vbrk.
      CLEAR: ls_invoice, ls_bseg.
      ls_kna1 = zcl_erp_master=>customer( ls_vbrk-kunrg ).
      ls_invoice-invoice = ls_vbrk-vbeln.
      ls_invoice-delivery = ls_vbrk-vgbel.
      ls_invoice-salesorder = ls_vbrk-aubel.
      ls_invoice-customer = ls_vbrk-kunrg.
      ls_invoice-customername = ls_kna1-name1.
      ls_invoice-invoicedate = ls_vbrk-fkdat.
      ls_invoice-netamount = ls_vbrk-netwr.
      ls_invoice-taxamount = ls_vbrk-mwsbk.
      ls_invoice-grossamount = ls_vbrk-netwr + ls_vbrk-mwsbk.
      ls_invoice-openamount = zcl_erp_payment=>open_amount( ls_vbrk-vbeln ).
      ls_invoice-currency = ls_vbrk-waers.
      ls_invoice-journalentry = ls_vbrk-belnr.
      SELECT SINGLE * FROM zbseg INTO ls_bseg
        WHERE mandt = sy-mandt AND belnr = ls_vbrk-belnr AND kunnr = ls_vbrk-kunrg.
      ls_invoice-payment = ls_bseg-augbl.
      ls_invoice-paymentdate = ls_bseg-augdt.
      ls_invoice-nextstep = c_next-done.
      IF ls_invoice-openamount > 0.
        ls_invoice-nextstep = c_next-collect.
      ENDIF.
      ls_invoice-nextsteptext = next_step_text( ls_invoice-nextstep ).
      APPEND ls_invoice TO rt_invoices.
    ENDLOOP.
  ENDMETHOD.

  METHOD journal.
    DATA lt_bkpf    TYPE STANDARD TABLE OF zbkpf WITH DEFAULT KEY.
    DATA ls_bkpf    TYPE zbkpf.
    DATA lt_bseg    TYPE STANDARD TABLE OF zbseg WITH DEFAULT KEY.
    DATA ls_bseg    TYPE zbseg.
    DATA ls_journal TYPE ty_journal.

    SELECT * FROM zbkpf INTO TABLE lt_bkpf
      WHERE mandt = sy-mandt ORDER BY belnr DESCENDING.
    SELECT * FROM zbseg INTO TABLE lt_bseg
      WHERE mandt = sy-mandt AND shkzg = zcl_erp_journal=>c_side-debit.
    LOOP AT lt_bkpf INTO ls_bkpf.
      CLEAR ls_journal.
      ls_journal-journalentry = ls_bkpf-belnr.
      ls_journal-entrytype = ls_bkpf-blart.
      ls_journal-postingdate = ls_bkpf-budat.
      ls_journal-text = ls_bkpf-bktxt.
      ls_journal-sourcetype = ls_bkpf-awtyp.
      ls_journal-source = ls_bkpf-awkey.
      ls_journal-currency = ls_bkpf-waers.
      LOOP AT lt_bseg INTO ls_bseg WHERE belnr = ls_bkpf-belnr.
        ls_journal-amount = ls_journal-amount + ls_bseg-dmbtr.
      ENDLOOP.
      APPEND ls_journal TO rt_journal.
    ENDLOOP.
  ENDMETHOD.

  METHOD journal_items.
    DATA lt_bseg TYPE STANDARD TABLE OF zbseg WITH DEFAULT KEY.
    DATA ls_bseg TYPE zbseg.
    DATA ls_ska1 TYPE zska1.
    DATA ls_item TYPE ty_journal_item.

    SELECT * FROM zbseg INTO TABLE lt_bseg
      WHERE mandt = sy-mandt ORDER BY belnr buzei.
    LOOP AT lt_bseg INTO ls_bseg.
      CLEAR ls_item.
      ls_ska1 = zcl_erp_master=>gl_account( ls_bseg-saknr ).
      ls_item-journalentry = ls_bseg-belnr.
      ls_item-item = ls_bseg-buzei.
      ls_item-account = ls_bseg-saknr.
      ls_item-accountname = ls_ska1-txt50.
      IF ls_bseg-shkzg = zcl_erp_journal=>c_side-debit.
        ls_item-debit = ls_bseg-dmbtr.
      ELSE.
        ls_item-credit = ls_bseg-dmbtr.
      ENDIF.
      ls_item-customer = ls_bseg-kunnr.
      ls_item-clearedby = ls_bseg-augbl.
      ls_item-currency = zcl_erp_master=>currency( ).
      APPEND ls_item TO rt_items.
    ENDLOOP.
  ENDMETHOD.

  METHOD accounts.
    DATA lt_balances TYPE zcl_erp_ledger=>ty_balances.
    DATA ls_balance  TYPE zcl_erp_ledger=>ty_balance.
    DATA ls_account  TYPE ty_account.

    lt_balances = zcl_erp_ledger=>trial_balance( ).
    LOOP AT lt_balances INTO ls_balance.
      ls_account-account = ls_balance-saknr.
      ls_account-name = ls_balance-txt50.
      ls_account-accounttype = ls_balance-ktoks.
      ls_account-debit = ls_balance-debit.
      ls_account-credit = ls_balance-credit.
      ls_account-currency = zcl_erp_master=>currency( ).
      APPEND ls_account TO rt_accounts.
    ENDLOOP.
  ENDMETHOD.

  METHOD steps.
    DATA lt_zstep TYPE STANDARD TABLE OF zstep WITH DEFAULT KEY.
    DATA ls_zstep TYPE zstep.
    DATA ls_step  TYPE ty_step.

    SELECT * FROM zstep INTO TABLE lt_zstep WHERE mandt = sy-mandt ORDER BY stepid.
    LOOP AT lt_zstep INTO ls_zstep.
      ls_step-step = ls_zstep-stepid.
      ls_step-steptype = ls_zstep-steptype.
      ls_step-salesorder = ls_zstep-vbeln.
      ls_step-document = ls_zstep-document.
      ls_step-text = ls_zstep-text.
      ls_step-stepdate = ls_zstep-erdat.
      ls_step-steptime = |{ ls_zstep-erzet TIME = ISO }|.
      APPEND ls_step TO rt_steps.
    ENDLOOP.
  ENDMETHOD.

  METHOD changes.
    DATA lt_field  TYPE STANDARD TABLE OF zstepr WITH DEFAULT KEY.
    DATA ls_field  TYPE zstepr.
    DATA lt_gloss  TYPE STANDARD TABLE OF zgloss WITH DEFAULT KEY.
    DATA ls_gloss  TYPE zgloss.
    DATA ls_change TYPE ty_change.

    SELECT * FROM zgloss INTO TABLE lt_gloss WHERE mandt = sy-mandt.
    SELECT * FROM zstepr INTO TABLE lt_field WHERE mandt = sy-mandt ORDER BY stepid seqnr.
    LOOP AT lt_field INTO ls_field.
      CLEAR: ls_change, ls_gloss.
      ls_change-step = ls_field-stepid.
      ls_change-sequence = ls_field-seqnr.
      ls_change-rownumber = ls_field-rownr.
      ls_change-tablename = ls_field-tabname.
      ls_change-operation = ls_field-rowchg.
      ls_change-fieldname = ls_field-fieldname.
      ls_change-oldvalue = ls_field-valold.
      ls_change-newvalue = ls_field-valnew.
      READ TABLE lt_gloss INTO ls_gloss
        WITH KEY tabname = ls_field-tabname fieldname = space.
      ls_change-tabletext = ls_gloss-text.
      ls_change-saptable = ls_gloss-sapname.
      CLEAR ls_gloss.
      READ TABLE lt_gloss INTO ls_gloss
        WITH KEY tabname = ls_field-tabname fieldname = ls_field-fieldname.
      ls_change-fieldtext = ls_gloss-text.
      ls_change-iskey = ls_gloss-keyflag.
      APPEND ls_change TO rt_changes.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
