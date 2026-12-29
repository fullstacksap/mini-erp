"! The ledger. Every process posts through this one method, and a document
"! that does not balance does not get in.
"!
"! Items are never changed or deleted once posted. The one exception is
"! clearing, which marks an open item as settled and touches no amount.
CLASS zcl_erp_journal DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF c_side,
                 debit  TYPE zbseg-shkzg VALUE 'S',
                 credit TYPE zbseg-shkzg VALUE 'H',
               END OF c_side.
    CONSTANTS: BEGIN OF c_type,
                 opening     TYPE zbkpf-blart VALUE 'SA',
                 goods_issue TYPE zbkpf-blart VALUE 'WL',
                 invoice     TYPE zbkpf-blart VALUE 'RV',
                 payment     TYPE zbkpf-blart VALUE 'DZ',
               END OF c_type.

    TYPES: BEGIN OF ty_header,
             blart TYPE zbkpf-blart,
             budat TYPE zbkpf-budat,
             awtyp TYPE zbkpf-awtyp,
             awkey TYPE zbkpf-awkey,
             bktxt TYPE zbkpf-bktxt,
           END OF ty_header.
    TYPES: BEGIN OF ty_item,
             saknr TYPE zbseg-saknr,
             shkzg TYPE zbseg-shkzg,
             dmbtr TYPE zbseg-dmbtr,
             kunnr TYPE zbseg-kunnr,
           END OF ty_item.
    TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.

    CLASS-METHODS post
      IMPORTING is_header       TYPE ty_header
                it_items        TYPE ty_items
      RETURNING VALUE(rv_belnr) TYPE zbkpf-belnr
      RAISING   zcx_erp.

    "! Marks the customer item of one document as settled by another.
    CLASS-METHODS clear_item
      IMPORTING iv_belnr    TYPE zbkpf-belnr
                iv_clearing TYPE zbkpf-belnr
                iv_date     TYPE zbseg-augdt
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS check_period
      IMPORTING iv_budat TYPE zbkpf-budat
      RAISING   zcx_erp.
    CLASS-METHODS check_item
      IMPORTING is_item TYPE ty_item
      RAISING   zcx_erp.
    CLASS-METHODS check_balance
      IMPORTING it_items TYPE ty_items
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_journal IMPLEMENTATION.
  METHOD post.
    DATA ls_item  TYPE ty_item.
    DATA ls_bkpf  TYPE zbkpf.
    DATA ls_bseg  TYPE zbseg.
    DATA lv_line  TYPE i.

    check_period( is_header-budat ).
    LOOP AT it_items INTO ls_item.
      check_item( ls_item ).
    ENDLOOP.
    check_balance( it_items ).

    rv_belnr = zcl_erp_number=>next( zcl_erp_number=>c_range-journal ).
    MOVE-CORRESPONDING is_header TO ls_bkpf.
    ls_bkpf-mandt = sy-mandt.
    ls_bkpf-belnr = rv_belnr.
    ls_bkpf-waers = zcl_erp_master=>currency( ).
    zcl_erp_store=>insert_row( iv_table = 'ZBKPF' is_row = ls_bkpf ).

    LOOP AT it_items INTO ls_item.
      lv_line = lv_line + 1.
      CLEAR ls_bseg.
      MOVE-CORRESPONDING ls_item TO ls_bseg.
      ls_bseg-mandt = sy-mandt.
      ls_bseg-belnr = rv_belnr.
      ls_bseg-buzei = lv_line.
      zcl_erp_store=>insert_row( iv_table = 'ZBSEG' is_row = ls_bseg ).
    ENDLOOP.
  ENDMETHOD.

  METHOD check_period.
    DATA ls_period TYPE zt001b.

    SELECT SINGLE * FROM zt001b INTO ls_period WHERE mandt = sy-mandt.
    IF sy-subrc <> 0 OR iv_budat < ls_period-frdat OR iv_budat > ls_period-todat.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'PERIOD_CLOSED'
          iv_text = |The books are closed for { iv_budat DATE = ISO }|.
    ENDIF.
  ENDMETHOD.

  METHOD check_item.
    DATA ls_account TYPE zska1.

    IF is_item-shkzg <> c_side-debit AND is_item-shkzg <> c_side-credit.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'BAD_SIDE'
          iv_text = 'An item is either a debit or a credit'.
    ENDIF.
    IF is_item-dmbtr <= 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'BAD_AMOUNT'
          iv_text = 'An item needs an amount above zero'.
    ENDIF.
    ls_account = zcl_erp_master=>gl_account( is_item-saknr ).
* Receivables is the sum of what single customers owe. An item without a
* customer would break that, and so would a customer on any other account.
    IF ls_account-mitkz = 'D' AND is_item-kunnr IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'CUSTOMER_MISSING'
          iv_text = |{ ls_account-txt50 } needs a customer|.
    ENDIF.
    IF ls_account-mitkz <> 'D' AND is_item-kunnr IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'CUSTOMER_NOT_ALLOWED'
          iv_text = |{ ls_account-txt50 } takes no customer|.
    ENDIF.
    IF is_item-kunnr IS NOT INITIAL.
      zcl_erp_master=>customer( is_item-kunnr ).
    ENDIF.
  ENDMETHOD.

  METHOD check_balance.
    DATA ls_item   TYPE ty_item.
    DATA lv_debit  TYPE zbseg-dmbtr.
    DATA lv_credit TYPE zbseg-dmbtr.

    LOOP AT it_items INTO ls_item.
      IF ls_item-shkzg = c_side-debit.
        lv_debit = lv_debit + ls_item-dmbtr.
      ELSE.
        lv_credit = lv_credit + ls_item-dmbtr.
      ENDIF.
    ENDLOOP.
    IF lv_debit <> lv_credit OR lv_debit = 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NOT_BALANCED'
          iv_text = |Debits { lv_debit } and credits { lv_credit } must be equal|.
    ENDIF.
  ENDMETHOD.

  METHOD clear_item.
    DATA ls_before TYPE zbseg.
    DATA ls_after  TYPE zbseg.

    SELECT SINGLE * FROM zbseg INTO ls_before
      WHERE mandt = sy-mandt AND belnr = iv_belnr AND kunnr <> space.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_OPEN_ITEM'
          iv_text = |Journal entry { iv_belnr } has no customer item|.
    ENDIF.
    IF ls_before-augbl IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'ALREADY_CLEARED'
          iv_text = |Journal entry { iv_belnr } was settled by { ls_before-augbl }|.
    ENDIF.
    ls_after = ls_before.
    ls_after-augbl = iv_clearing.
    ls_after-augdt = iv_date.
    zcl_erp_store=>update_row( iv_table  = 'ZBSEG'
                               is_before = ls_before
                               is_after  = ls_after ).
  ENDMETHOD.
ENDCLASS.
