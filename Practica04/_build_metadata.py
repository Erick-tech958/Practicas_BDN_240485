import re, json, pathlib, collections, datetime
src=pathlib.Path('backups/240485_28.10.26.sql').read_text(encoding='utf-8',errors='replace')
migration=pathlib.Path('scripts/practica04_compras_migration.sql').read_text(encoding='utf-8',errors='replace')
ddl=src+'\n'+migration
# Count value tuples only in mysqldump data blocks; never execute the SQL.
def count_dump_rows(sql):
    counts=collections.Counter()
    sections=list(re.finditer(r'(?im)^-- Dumping data for table `([^`]+)`\s*$',sql))
    for index, marker in enumerate(sections):
        stop=sections[index+1].start() if index+1<len(sections) else len(sql)
        unlock=sql.find('UNLOCK TABLES;',marker.end(),stop)
        if unlock>=0: stop=unlock
        block=sql[marker.end():stop]
        for insert in re.finditer(r'(?is)\bINSERT\s+INTO\s+`([^`]+)`\s*(?:\([^;]*?\)\s*)?VALUES\s*',block):
            table=insert.group(1); pos=insert.end(); depth=0; quote=None; escaped=False; tuples=0
            while pos<len(block):
                char=block[pos]
                if quote:
                    if escaped: escaped=False
                    elif char=='\\': escaped=True
                    elif char==quote:
                        if pos+1<len(block) and block[pos+1]==quote: pos+=1
                        else: quote=None
                elif char in "'\"`": quote=char
                elif char=='(':
                    if depth==0: tuples+=1
                    depth+=1
                elif char==')': depth=max(0,depth-1)
                elif char==';' and depth==0: break
                pos+=1
            counts[table]+=tuples
    return counts
row_counts=count_dump_rows(src)
tables={}
for m in re.finditer(r'CREATE TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?`?([^`\s]+)`?\s*\((.*?)\)\s*ENGINE\s*=\s*([^;]+);',ddl,re.I|re.S):
    name,body,engine=m.group(1),m.group(2),m.group(3)
    t={'name':name,'engine':engine.split()[0],'columns':[],'indexes':[],'checks':[],'primaryKey':[],'foreignKeys':[],'rows':None,'countStatus':'Conteo no disponible en el respaldo','entityType':'Fuerte'}
    for raw in body.splitlines():
        line=raw.strip().rstrip(',')
        cm=re.match(r'`?([^`\s]+)`?\s+(.+)',line)
        if cm and cm.group(1).upper() in {'PRIMARY','CONSTRAINT','KEY','UNIQUE','FOREIGN','CHECK'}: cm=None
        if cm:
            col,rest=cm.groups()
            typem=re.match(r'([a-zA-Z]+(?:\s+unsigned)?(?:\s+zerofill)?)\s*(\([^)]*\))?',rest,re.I)
            typ=typem.group(1).upper() if typem else rest.split()[0].upper()
            size=typem.group(2)[1:-1] if typem and typem.group(2) else None
            enumvals=re.findall(r"'((?:\\'|[^'])*)'",size or '') if typ in ('ENUM','SET') else []
            null='NOT NULL' not in rest.upper()
            defaultm=re.search(r'\bDEFAULT\s+((?:\'[^\']*\')|(?:b\'[^\']*\')|(?:CURRENT_TIMESTAMP(?:\(\))?)|(?:NULL)|(?:[^\s,]+))',rest,re.I)
            coldata={'name':col,'type':typ+(f'({size})' if size else ''),'length':None,'precision':None,'scale':None,'nullable':null,'default':defaultm.group(1) if defaultm else None,'autoIncrement':'AUTO_INCREMENT' in rest.upper(),'primaryKey':False,'foreignKeys':[],'unique':False,'checks':[],'indexes':[],'enumValues':enumvals,'technicalDomain':typ+(f'({size})' if size else ''),'functionalDomain':'Dominio funcional no especificado en el respaldo','classification':{'values':'Monovalorado (inferido)','composition':'Simple (inferido)','storage':'Almacenado','required':'Opcional' if null else 'Obligatorio','function':'Atributo no clave','nature':'Temporal' if any(x in typ for x in ['DATE','TIME','YEAR']) else ('Cuantitativa' if any(x in typ for x in ['INT','DECIMAL','FLOAT','DOUBLE','BIT']) else 'Cualitativa nominal'),'confidence':'Inferida; validar según reglas de negocio'}}
            if size and typ not in ('ENUM','SET'):
                nums=[int(x) for x in size.split(',') if x.strip().isdigit()]
                if len(nums)==1: coldata['length']=nums[0]
                elif len(nums)==2: coldata['precision'],coldata['scale']=nums
            t['columns'].append(coldata); continue
        pm=re.match(r'PRIMARY KEY\s*\((.*?)\)',line,re.I)
        if pm:
            t['primaryKey']=re.findall(r'`?([^`,()\s]+)`?',pm.group(1)); continue
        fm=re.match(r'(?:CONSTRAINT\s+`?([^`\s]+)`?\s+)?FOREIGN KEY\s*\((.*?)\)\s+REFERENCES\s+`?([^`\s]+)`?\s*\((.*?)\)(.*)',line,re.I)
        if fm:
            cols=re.findall(r'`?([^`,()\s]+)`?',fm.group(2)); refcols=re.findall(r'`?([^`,()\s]+)`?',fm.group(4)); namekey=fm.group(1) or f'FK_{name}_{len(t["foreignKeys"])+1}'; tail=fm.group(5)
            t['foreignKeys'].append({'name':namekey,'columns':cols,'targetTable':fm.group(3),'targetColumns':refcols,'onDelete':(re.search(r'ON DELETE (CASCADE|SET NULL|RESTRICT|NO ACTION)',tail,re.I) or [None,None])[1],'onUpdate':(re.search(r'ON UPDATE (CASCADE|SET NULL|RESTRICT|NO ACTION)',tail,re.I) or [None,None])[1]}); continue
        km=re.match(r'(?:UNIQUE\s+)?(?:KEY|INDEX)\s+`?([^`\s]+)`?\s*\((.*?)\)',line,re.I)
        if km:
            t['indexes'].append({'name':km.group(1),'columns':re.findall(r'`?([^`,()\s]+)`?',km.group(2)),'unique':line.upper().startswith('UNIQUE')}); continue
        cm=re.match(r'(?:CONSTRAINT\s+`([^`]+)`\s+)?CHECK\s*\((.*)\)',line,re.I)
        if cm: t['checks'].append({'name':cm.group(1),'expression':cm.group(2)})
    for c in t['columns']:
        c['primaryKey']=c['name'] in t['primaryKey']
        if c['primaryKey']: c['classification']['function']='Clave primaria'
    for fk in t['foreignKeys']:
        for c in t['columns']:
            if c['name'] in fk['columns']:
                c['foreignKeys'].append(fk['name']); c['classification']['function']='Clave foránea' if not c['primaryKey'] else 'Clave primaria y foránea'
    for ix in t['indexes']:
        for c in t['columns']:
            if c['name'] in ix['columns']:
                c['indexes'].append(ix['name']); c['unique'] |= ix['unique']
    for chk in t['checks']:
        for c in t['columns']:
            if f'`{c["name"]}`' in chk['expression']: c['checks'].append(chk)
    t['rows']=row_counts.get(name,0); t['countStatus']='Exacto desde INSERT' if t['rows'] else 'Cero filas declaradas en el bloque de datos'
    t['formalNotation']=name+'('+', '.join(c['name'] for c in t['columns'])+')'
    t['entityType']='Asociativa' if len(t['foreignKeys'])>=2 and len(t['primaryKey'])>=2 and set(t['primaryKey']).issubset({x for f in t['foreignKeys'] for x in f['columns']}) else 'Fuerte'
    tables[name]=t
# Apply the ALTER TABLE additions from the migration to the metadata graph.
def add_column(table, name, typ, nullable=False, default=None, enum_values=None):
    t=tables[table]
    if any(c['name']==name for c in t['columns']): return
    nature='Temporal' if any(x in typ for x in ['DATE','TIME','YEAR']) else ('Cuantitativa' if any(x in typ for x in ['INT','DECIMAL','FLOAT','DOUBLE','BIT']) else 'Cualitativa nominal')
    t['columns'].append({'name':name,'type':typ,'length':None,'precision':None,'scale':None,'nullable':nullable,'default':default,'autoIncrement':False,'primaryKey':False,'foreignKeys':[],'unique':False,'checks':[],'indexes':[],'enumValues':enum_values or [],'technicalDomain':typ,'functionalDomain':'Dominio funcional de la simulación de compra','classification':{'values':'Monovalorado','composition':'Simple','storage':'Almacenado','required':'Opcional' if nullable else 'Obligatorio','function':'Atributo no clave','nature':nature,'confidence':'Declarado en la migración de Práctica 04'}})
def add_fk(table, name, columns, target, target_columns):
    t=tables[table]
    t['foreignKeys']=[f for f in t['foreignKeys'] if f['name']!=name]
    t['foreignKeys'].append({'name':name,'columns':columns,'targetTable':target,'targetColumns':target_columns,'onDelete':None,'onUpdate':None})
    for col in columns:
        c=next((c for c in t['columns'] if c['name']==col),None)
        if c:
            c['foreignKeys']=[x for x in c['foreignKeys'] if x!=name]+[name]
            c['classification']['function']='Clave foránea'
def add_index(table, name, columns, unique=False):
    t=tables[table]
    if not any(ix['name']==name for ix in t['indexes']):
        t['indexes'].append({'name':name,'columns':columns,'unique':unique})
    for col in columns:
        c=next((c for c in t['columns'] if c['name']==col),None)
        if c and name not in c['indexes']: c['indexes'].append(name)

tables['tb_payments']['foreignKeys']=[f for f in tables['tb_payments']['foreignKeys'] if f['name']!='fk_payments_buyer_orders']
for col in tables['tb_payments']['columns']:
    if col['name']=='order_ID':
        col['foreignKeys']=[fk for fk in col['foreignKeys'] if fk!='fk_payments_buyer_orders']
add_fk('tb_buyer_orders','fk_buyer_orders_order',['order_ID'],'tb_orders',['ID'])
add_fk('tb_payments','fk_payments_order_header',['order_ID'],'tb_orders',['ID'])
add_column('tb_payments','user_payment_method_ID','BIGINT UNSIGNED',True)
add_column('tb_payments','installment_number','TINYINT UNSIGNED',True)
add_column('tb_payments','installment_count','TINYINT UNSIGNED',True)
add_fk('tb_payments','fk_payments_saved_method',['user_payment_method_ID'],'tbd_user_payment_methods',['ID'])
for c in tables['tb_payments']['columns']:
    if c['name']=='payment_method':
        c['type']="ENUM('Card','SPEI','Transfer','Cash','Coupon')"
        c['technicalDomain']=c['type']; c['enumValues']=['Card','SPEI','Transfer','Cash','Coupon']
add_column('tb_shipments','pickup_point_ID','INT UNSIGNED',True)
add_fk('tb_shipments','fk_shipments_pickup_point',['pickup_point_ID'],'tb_pickup_points',['ID'])
for c in tables['tb_shipments']['columns']:
    if c['name']=='shipment_status':
        c['enumValues']=['Pending','Preparing','Shipped','InTransit','ReadyForPickup','Delivered','Collected','Failed','Returned']
        c['type']='ENUM('+','.join(repr(x) for x in c['enumValues'])+')'; c['technicalDomain']=c['type']
add_fk('tbd_carts_items','fk_cart_items_cart',['cart_ID'],'tb_carts',['ID'])
add_fk('tbd_carts_items','fk_cart_items_product',['product_ID'],'tb_products',['ID'])
add_fk('tbd_carts_items','fk_cart_items_offer',['provider_ID','product_ID'],'tbd_products_users_providers',['user_ID','product_ID'])
add_fk('tbd_order_items','fk_order_items_product',['product_offer_ID'],'tb_products',['ID'])
add_column('tbd_order_items','cancelled_quantity','INT UNSIGNED',False,'0')
for tname,ixname,cols in [
    ('tbd_carts_items','idx_cart_items_offer',['provider_ID','product_ID']),
    ('tb_buyer_orders','idx_buyer_orders_order',['order_ID']),
    ('tb_payments','idx_payments_order',['order_ID']),
    ('tb_payments','idx_payments_user_method',['user_payment_method_ID']),
    ('tb_shipments','idx_shipments_pickup_point',['pickup_point_ID']),
]: add_index(tname,ixname,cols)
for col in tables['tbd_carts_items']['columns']:
    if col['name'] in ('cart_ID','provider_ID','product_ID','quantity'):
        col['type']='INT UNSIGNED'; col['technicalDomain']=col['type']
for tname,colname,fkname,expression in [('tbd_carts_items','quantity','chk_cart_item_quantity','quantity > 0'),('tbd_order_items','quantity','chk_order_items_quantity','quantity > 0'),('tbd_order_items','cancelled_quantity','chk_order_items_cancelled_quantity','cancelled_quantity <= quantity')]:
    tables[tname]['checks'].append({'name':fkname,'expression':expression})
    next(c for c in tables[tname]['columns'] if c['name']==colname)['checks'].append({'name':fkname,'expression':expression})
for t in tables.values():
    t['formalNotation']=t['name']+'('+', '.join(c['name'] for c in t['columns'])+')'
# Avoid claiming row counts: dump includes updates and is not a reliable final-state reconstruction.
# Detect database objects conservatively from mysqldump wrappers.
relations=[]
for t in tables.values():
    for fk in t['foreignKeys']:
        relations.append({'name':fk['name'],'fromTable':t['name'],'fromColumns':fk['columns'],'toTable':fk['targetTable'],'toColumns':fk['targetColumns'],'explicit':True,'onDelete':fk['onDelete'],'onUpdate':fk['onUpdate'],'cardinality':'1:N (destino a origen; FK no única)','type':'Identificadora' if set(fk['columns']).issubset(t['primaryKey']) else 'No identificadora'})
for t in tables.values():
    for c in t['columns']:
        if c['foreignKeys'] and c['unique']:
            for rel in relations:
                if rel['fromTable']==t['name'] and c['name'] in rel['fromColumns']: rel['cardinality']='1:1 (FK única)'
views=re.findall(r'(?i)CREATE\s+(?:OR\s+REPLACE\s+)?VIEW\s+`([^`]+)`',src)
triggers=re.findall(r'(?i)TRIGGER\s+`([^`]+)`',src)
procedures=re.findall(r'(?i)PROCEDURE\s+`([^`]+)`',src)
procedures+=re.findall(r'(?i)CREATE\s+PROCEDURE\s+`?([^`\s(]+)`?',migration)
functions=re.findall(r'(?i)FUNCTION\s+`([^`]+)`',src)
meta={'database':'db_test','source':'240485_28.10.26.sql + practica04_compras_migration.sql','engine':'MySQL 8.0 / InnoDB','generated':datetime.date.today().isoformat(),'tables':list(tables.values()),'relations':relations,'objects':{'views':views,'triggers':triggers,'procedures':procedures,'functions':functions},'counts':{'tables':len(tables),'columns':sum(len(t['columns']) for t in tables.values()),'primaryKeys':sum(bool(t['primaryKey']) for t in tables.values()),'foreignKeys':len(relations),'indexes':sum(len(t['indexes'])+bool(t['primaryKey']) for t in tables.values()),'views':len(views),'triggers':len(triggers),'procedures':len(procedures),'functions':len(functions),'verifiedRows':sum(row_counts.get(n,0) for n in tables)},'notes':['El esquema documentado combina el respaldo base con la migraci?n SQL de Pr?ctica 04; la migraci?n no se ejecut? en un servidor MySQL.','Los conteos de filas corresponden al respaldo base; las tablas nuevas de la migraci?n comienzan vac?as.','Descripciones funcionales y algunas clasificaciones conceptuales son inferencias de los nombres y tipos.','El diagrama muestra ?nicamente claves for?neas declaradas en el respaldo o en la migraci?n.']}
pathlib.Path('data').mkdir(exist_ok=True)
pathlib.Path('data/schema.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2),encoding='utf-8')
print('tables',len(tables),'columns',meta['counts']['columns'],'fks',len(relations),'indexes',meta['counts']['indexes'],'objs',meta['objects'])
print('empty tables', [n for n,t in tables.items() if not t['columns']])
