"! Serves ZERP_SRV. Translates between OData and the ERP's classes, and
"! turns their refusals into OData errors. It decides nothing.
CLASS zcl_zerp_dpc_ext DEFINITION PUBLIC INHERITING FROM zcl_zerp_dpc CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS /iwbep/if_mgw_appl_srv_runtime~get_entityset REDEFINITION.
    METHODS /iwbep/if_mgw_appl_srv_runtime~get_entity REDEFINITION.
    METHODS /iwbep/if_mgw_appl_srv_runtime~create_deep_entity REDEFINITION.
    METHODS /iwbep/if_mgw_appl_srv_runtime~execute_action REDEFINITION.
  PRIVATE SECTION.
    "! The rows of a set that match the request.
    METHODS rows
      IMPORTING iv_set         TYPE string
                it_keys        TYPE /iwbep/t_mgw_name_value_pair OPTIONAL
                it_filter      TYPE /iwbep/t_mgw_select_option OPTIONAL
                it_order       TYPE /iwbep/t_mgw_sorting_order OPTIONAL
                is_paging      TYPE /iwbep/s_mgw_paging OPTIONAL
      EXPORTING er_rows        TYPE REF TO data
                ev_count       TYPE i
      RAISING   zcx_erp.
    "! The one row of a set with this key, or nothing.
    METHODS row
      IMPORTING iv_set        TYPE string
                it_keys       TYPE /iwbep/t_mgw_name_value_pair
      RETURNING VALUE(rr_row) TYPE REF TO data
      RAISING   zcx_erp.
    METHODS row_by_id
      IMPORTING iv_set        TYPE string
                iv_key        TYPE string
                iv_id         TYPE csequence
      RETURNING VALUE(rr_row) TYPE REF TO data
      RAISING   zcx_erp.
    METHODS parameter
      IMPORTING it_parameter    TYPE /iwbep/t_mgw_name_value_pair
                iv_name         TYPE string
      RETURNING VALUE(rv_value) TYPE string.
    "! Day one has to exist before anybody looks. A read commits nothing by
    "! itself, so this does.
    METHODS open_the_books
      RAISING zcx_erp.
    METHODS refuse
      IMPORTING ix_erp TYPE REF TO zcx_erp
      RAISING   /iwbep/cx_mgw_busi_exception.
ENDCLASS.

CLASS zcl_zerp_dpc_ext IMPLEMENTATION.
  METHOD refuse.
    RAISE EXCEPTION TYPE /iwbep/cx_mgw_busi_exception
      EXPORTING
        message  = ix_erp->get_text( )
        previous = ix_erp.
  ENDMETHOD.

  METHOD open_the_books.
    IF zcl_erp_opening=>ensure( ) = abap_true.
      COMMIT WORK.
    ENDIF.
  ENDMETHOD.

  METHOD parameter.
    DATA ls_parameter TYPE /iwbep/s_mgw_name_value_pair.

    READ TABLE it_parameter INTO ls_parameter WITH KEY name = iv_name.
    IF sy-subrc = 0.
      rv_value = ls_parameter-value.
    ENDIF.
  ENDMETHOD.

  METHOD rows.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    CASE iv_set.
      WHEN 'CustomerSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_customers.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>customers( ).
      WHEN 'MaterialSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_materials.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>materials( ).
      WHEN 'SalesOrderSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_orders.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>orders( ).
      WHEN 'SalesOrderItemSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_order_items.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>order_items( ).
      WHEN 'DeliverySet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_deliveries.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>deliveries( ).
      WHEN 'DeliveryItemSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_delivery_items.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>delivery_items( ).
      WHEN 'InvoiceSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_invoices.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>invoices( ).
      WHEN 'JournalEntrySet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_journals.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>journal( ).
      WHEN 'JournalItemSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_journal_items.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>journal_items( ).
      WHEN 'AccountSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_accounts.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>accounts( ).
      WHEN 'StepSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_steps.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>steps( ).
      WHEN 'StepChangeSet'.
        CREATE DATA er_rows TYPE zcl_erp_view=>ty_changes.
        ASSIGN er_rows->* TO <lt_rows>.
        <lt_rows> = zcl_erp_view=>changes( ).
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'NO_ENTITY_SET'
            iv_text = |{ iv_set } is not served|.
    ENDCASE.
    ev_count = zcl_erp_query=>apply( EXPORTING it_keys   = it_keys
                                               it_filter = it_filter
                                               it_order  = it_order
                                               iv_skip   = is_paging-skip
                                               iv_top    = is_paging-top
                                     CHANGING  ct_rows   = <lt_rows> ).
  ENDMETHOD.

  METHOD row.
    DATA lr_rows TYPE REF TO data.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row>  TYPE any.

    rows( EXPORTING iv_set = iv_set it_keys = it_keys IMPORTING er_rows = lr_rows ).
    ASSIGN lr_rows->* TO <lt_rows>.
    READ TABLE <lt_rows> INDEX 1 ASSIGNING <ls_row>.
    IF sy-subrc = 0.
      copy_data_to_ref( EXPORTING is_data = <ls_row> CHANGING cr_data = rr_row ).
    ENDIF.
  ENDMETHOD.

  METHOD row_by_id.
    DATA lt_keys TYPE /iwbep/t_mgw_name_value_pair.
    DATA ls_key  TYPE /iwbep/s_mgw_name_value_pair.

    ls_key-name = iv_key.
    ls_key-value = iv_id.
    APPEND ls_key TO lt_keys.
    rr_row = row( iv_set = iv_set it_keys = lt_keys ).
  ENDMETHOD.

  METHOD /iwbep/if_mgw_appl_srv_runtime~get_entityset.
    DATA lx_erp   TYPE REF TO zcx_erp.
    DATA lv_count TYPE i.

    TRY.
        open_the_books( ).
        rows( EXPORTING iv_set    = iv_entity_set_name
                        it_keys   = it_key_tab
                        it_filter = it_filter_select_options
                        it_order  = it_order
                        is_paging = is_paging
              IMPORTING er_rows   = er_entityset
                        ev_count  = lv_count ).
        es_response_context-inlinecount = lv_count.
      CATCH zcx_erp INTO lx_erp.
        refuse( lx_erp ).
    ENDTRY.
  ENDMETHOD.

  METHOD /iwbep/if_mgw_appl_srv_runtime~get_entity.
    DATA lx_erp TYPE REF TO zcx_erp.

    TRY.
        open_the_books( ).
        er_entity = row( iv_set = iv_entity_set_name it_keys = it_key_tab ).
      CATCH zcx_erp INTO lx_erp.
        refuse( lx_erp ).
    ENDTRY.
  ENDMETHOD.

  METHOD /iwbep/if_mgw_appl_srv_runtime~create_deep_entity.
    DATA ls_deep   TYPE zcl_zerp_mpc_ext=>ts_salesorder_deep.
    DATA ls_result TYPE zcl_zerp_mpc_ext=>ts_salesorder_deep.
    DATA ls_wanted TYPE zcl_zerp_mpc=>ts_salesorderitem.
    DATA ls_header TYPE zcl_erp_order=>ty_header.
    DATA lt_items  TYPE zcl_erp_order=>ty_items.
    DATA ls_item   TYPE zcl_erp_order=>ty_item.
    DATA lr_order  TYPE REF TO data.
    DATA lx_erp    TYPE REF TO zcx_erp.
    FIELD-SYMBOLS <ls_order> TYPE any.

    IF iv_entity_set_name <> 'SalesOrderSet'.
      RAISE EXCEPTION TYPE /iwbep/cx_mgw_busi_exception
        EXPORTING
          message = |{ iv_entity_set_name } cannot be created|.
    ENDIF.
    io_data_provider->read_entry_data( IMPORTING es_data = ls_deep ).
    ls_header-kunnr = ls_deep-customer.
    ls_header-audat = ls_deep-orderdate.
    LOOP AT ls_deep-to_items INTO ls_wanted.
      ls_item-matnr = ls_wanted-material.
      ls_item-kwmeng = ls_wanted-quantity.
      APPEND ls_item TO lt_items.
    ENDLOOP.
    TRY.
        open_the_books( ).
        lr_order = row_by_id( iv_set = `SalesOrderSet`
                              iv_key = `SalesOrder`
                              iv_id  = zcl_erp_process=>take_order( is_header = ls_header
                                                                    it_items  = lt_items ) ).
      CATCH zcx_erp INTO lx_erp.
        refuse( lx_erp ).
    ENDTRY.
    ASSIGN lr_order->* TO <ls_order>.
    MOVE-CORRESPONDING <ls_order> TO ls_result.
    copy_data_to_ref( EXPORTING is_data = ls_result CHANGING cr_data = er_deep_entity ).
  ENDMETHOD.

  METHOD /iwbep/if_mgw_appl_srv_runtime~execute_action.
    DATA lv_id     TYPE c LENGTH 10.
    DATA lv_date   TYPE d.
    DATA lv_posted TYPE string.
    DATA lx_erp    TYPE REF TO zcx_erp.

    lv_posted = parameter( it_parameter = it_parameter iv_name = `PostingDate` ).
    IF lv_posted IS NOT INITIAL.
      lv_date = lv_posted.
    ENDIF.
    TRY.
        open_the_books( ).
        CASE iv_action_name.
          WHEN 'DeliverOrder'.
            lv_id = parameter( it_parameter = it_parameter iv_name = `SalesOrder` ).
            lv_id = zcl_erp_process=>plan_delivery(
              iv_order   = lv_id
              iv_partial = boolc( parameter( it_parameter = it_parameter iv_name = `Partial` ) = `X` ) ).
            er_data = row_by_id( iv_set = `DeliverySet` iv_key = `Delivery` iv_id = lv_id ).
          WHEN 'PostGoodsIssue'.
            lv_id = parameter( it_parameter = it_parameter iv_name = `Delivery` ).
            zcl_erp_process=>ship( iv_delivery = lv_id iv_date = lv_date ).
            er_data = row_by_id( iv_set = `DeliverySet` iv_key = `Delivery` iv_id = lv_id ).
          WHEN 'BillDelivery'.
            lv_id = parameter( it_parameter = it_parameter iv_name = `Delivery` ).
            lv_id = zcl_erp_process=>bill( iv_delivery = lv_id iv_date = lv_date ).
            er_data = row_by_id( iv_set = `InvoiceSet` iv_key = `Invoice` iv_id = lv_id ).
          WHEN 'ReceivePayment'.
            lv_id = parameter( it_parameter = it_parameter iv_name = `Invoice` ).
            zcl_erp_process=>collect( iv_invoice = lv_id iv_date = lv_date ).
            er_data = row_by_id( iv_set = `InvoiceSet` iv_key = `Invoice` iv_id = lv_id ).
          WHEN 'StartOver'.
            zcl_erp_opening=>start_over( ).
            rows( EXPORTING iv_set = `AccountSet` IMPORTING er_rows = er_data ).
          WHEN OTHERS.
            RAISE EXCEPTION TYPE zcx_erp
              EXPORTING
                iv_code = 'NO_FUNCTION'
                iv_text = |There is no function { iv_action_name }|.
        ENDCASE.
      CATCH zcx_erp INTO lx_erp.
        refuse( lx_erp ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
