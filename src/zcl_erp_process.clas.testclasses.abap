CLASS ltcl_process DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES ty_fields TYPE STANDARD TABLE OF zstepr WITH DEFAULT KEY.

    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS order
      RETURNING VALUE(rv_order) TYPE zvbak-vbeln
      RAISING   zcx_erp.
    METHODS fields_of_last_step
      IMPORTING iv_type          TYPE zstep-steptype
      RETURNING VALUE(rt_fields) TYPE ty_fields.
    METHODS value
      IMPORTING it_fields       TYPE ty_fields
                iv_table        TYPE zstepr-tabname
                iv_field        TYPE zstepr-fieldname
      RETURNING VALUE(rs_field) TYPE zstepr.
    METHODS rows_match_the_tables FOR TESTING RAISING zcx_erp.
    METHODS shipping_shows_before_and_now FOR TESTING RAISING zcx_erp.
    METHODS a_refused_step_leaves_no_trace FOR TESTING RAISING zcx_erp.
    METHODS the_whole_cycle_is_told FOR TESTING RAISING zcx_erp.
    METHODS every_field_has_a_name FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_process IMPLEMENTATION.
  METHOD setup.
    zcl_erp_opening=>start_over( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD order.
    DATA ls_header TYPE zcl_erp_order=>ty_header.
    DATA lt_items  TYPE zcl_erp_order=>ty_items.
    DATA ls_item   TYPE zcl_erp_order=>ty_item.

    ls_header-kunnr = 'C1000'.
    ls_item-matnr = 'AC-1000'.
    ls_item-kwmeng = 2.
    APPEND ls_item TO lt_items.
    rv_order = zcl_erp_process=>take_order( is_header = ls_header it_items = lt_items ).
  ENDMETHOD.

  METHOD fields_of_last_step.
    DATA lt_steps TYPE STANDARD TABLE OF zstep WITH DEFAULT KEY.
    DATA ls_step  TYPE zstep.

    SELECT * FROM zstep INTO TABLE lt_steps WHERE mandt = sy-mandt ORDER BY stepid DESCENDING.
    READ TABLE lt_steps INTO ls_step INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_step-steptype exp = iv_type ).
    SELECT * FROM zstepr INTO TABLE rt_fields
      WHERE mandt = sy-mandt AND stepid = ls_step-stepid ORDER BY seqnr.
  ENDMETHOD.

  METHOD value.
    READ TABLE it_fields INTO rs_field WITH KEY tabname = iv_table fieldname = iv_field.
    cl_abap_unit_assert=>assert_equals( act = sy-subrc exp = 0 msg = |{ iv_table }-{ iv_field }| ).
  ENDMETHOD.

  METHOD rows_match_the_tables.
* the log is compared with what the database holds
    DATA lv_order  TYPE zvbak-vbeln.
    DATA ls_vbak   TYPE zvbak.
    DATA lt_fields TYPE ty_fields.
    DATA ls_field  TYPE zstepr.
    FIELD-SYMBOLS <lv_value> TYPE any.

    lv_order = order( ).
    lt_fields = fields_of_last_step( zcl_erp_step=>c_type-order ).
    SELECT SINGLE * FROM zvbak INTO ls_vbak WHERE mandt = sy-mandt AND vbeln = lv_order.
    LOOP AT lt_fields INTO ls_field WHERE tabname = 'ZVBAK'.
      ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE ls_vbak TO <lv_value>.
      cl_abap_unit_assert=>assert_equals( act = condense( ls_field-valnew )
                                          exp = condense( |{ <lv_value> }| )
                                          msg = ls_field-fieldname ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = sy-subrc exp = 0 ).
  ENDMETHOD.

  METHOD shipping_shows_before_and_now.
    DATA lt_fields TYPE ty_fields.
    DATA ls_field  TYPE zstepr.

    zcl_erp_process=>ship( zcl_erp_process=>plan_delivery( order( ) ) ).
    lt_fields = fields_of_last_step( zcl_erp_step=>c_type-ship ).
    ls_field = value( it_fields = lt_fields iv_table = 'ZMARD' iv_field = 'LABST' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-rowchg exp = 'U' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-valold exp = '10' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-valnew exp = '8' ).
    ls_field = value( it_fields = lt_fields iv_table = 'ZMBEW' iv_field = 'SALK3' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-valnew exp = '8000.00' ).
    ls_field = value( it_fields = lt_fields iv_table = 'ZBSEG' iv_field = 'DMBTR' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-rowchg exp = 'I' ).
    cl_abap_unit_assert=>assert_equals( act = ls_field-valnew exp = '2000.00' ).
  ENDMETHOD.

  METHOD a_refused_step_leaves_no_trace.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lt_before TYPE ty_fields.
    DATA lt_after  TYPE ty_fields.
    DATA ls_field  TYPE zstepr.

    lv_order = order( ).
    zcl_erp_process=>plan_delivery( lv_order ).
    lt_before = fields_of_last_step( zcl_erp_step=>c_type-deliver ).
    TRY.
        zcl_erp_process=>plan_delivery( lv_order ).
        cl_abap_unit_assert=>fail( 'an order was delivered twice' ).
      CATCH zcx_erp.
        lt_after = fields_of_last_step( zcl_erp_step=>c_type-deliver ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = lines( lt_after ) exp = lines( lt_before ) ).
* and the next step tells only its own story
    order( ).
    LOOP AT fields_of_last_step( zcl_erp_step=>c_type-order ) INTO ls_field WHERE tabname = 'ZLIKP'.
      cl_abap_unit_assert=>fail( 'a row of another step was told' ).
    ENDLOOP.
  ENDMETHOD.

  METHOD the_whole_cycle_is_told.
    DATA lv_order    TYPE zvbak-vbeln.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA lt_steps    TYPE STANDARD TABLE OF zstep WITH DEFAULT KEY.
    DATA ls_step     TYPE zstep.
    DATA lv_types    TYPE string.

    lv_order = order( ).
    lv_delivery = zcl_erp_process=>plan_delivery( lv_order ).
    zcl_erp_process=>ship( lv_delivery ).
    zcl_erp_process=>collect( zcl_erp_process=>bill( lv_delivery ) ).
    SELECT * FROM zstep INTO TABLE lt_steps WHERE mandt = sy-mandt ORDER BY stepid.
    LOOP AT lt_steps INTO ls_step.
      lv_types = |{ lv_types } { ls_step-steptype }|.
      IF ls_step-steptype <> zcl_erp_step=>c_type-opening.
        cl_abap_unit_assert=>assert_equals( act = ls_step-vbeln exp = lv_order ).
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_types
                                        exp = ` OPENING ORDER DELIVER SHIP BILL COLLECT` ).
  ENDMETHOD.

  METHOD every_field_has_a_name.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA lt_fields   TYPE ty_fields.
    DATA ls_field    TYPE zstepr.
    DATA lv_text     TYPE zgloss-text.

    lv_delivery = zcl_erp_process=>plan_delivery( order( ) ).
    zcl_erp_process=>ship( lv_delivery ).
    zcl_erp_process=>collect( zcl_erp_process=>bill( lv_delivery ) ).
    SELECT * FROM zstepr INTO TABLE lt_fields WHERE mandt = sy-mandt.
    LOOP AT lt_fields INTO ls_field.
      CLEAR lv_text.
      SELECT SINGLE text FROM zgloss INTO lv_text
        WHERE mandt = sy-mandt AND tabname = ls_field-tabname AND fieldname = ls_field-fieldname.
      cl_abap_unit_assert=>assert_not_initial( act = lv_text
                                               msg = |{ ls_field-tabname }-{ ls_field-fieldname }| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
